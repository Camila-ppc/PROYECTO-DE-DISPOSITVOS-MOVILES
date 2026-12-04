import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/alerta.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/tiempo.dart';
import '../services/busqueda_service.dart';
import '../services/match_service.dart';
import '../services/nube_service.dart';
import '../services/ocr_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/estado_chip.dart';
import '../widgets/icono_destacado.dart';
import '../widgets/item_imagen.dart';
import '../widgets/pista_coincidencia.dart';
import '../widgets/tarjeta.dart';
import 'alertas_screen.dart';
import 'coincidencias_screen.dart';
import 'detalle_screen.dart';
import 'perfil_screen.dart';
import 'publish_screen.dart';
import 'reconocer_texto_screen.dart';

enum _TipoReporte { todos, perdidos, encontrados }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Item> _items = [];
  final List<Alerta> _alertas = [];
  final _busquedaController = TextEditingController();
  final _scrollInicio = ScrollController();
  String? _categoria;
  _TipoReporte _tipo = _TipoReporte.todos;
  bool _cargando = true;
  bool _errorCarga = false;
  bool _errorGuardado = false;
  bool _recuperado = false;
  int _busquedasEnCurso = 0;
  int _tab = 0;
  Future<bool> _guardadoPendiente = Future.value(true);
  Timer? _timerNube;
  final Map<String, String> _subido = {}; // id -> última versión en la nube
  bool _sincronizando = false;
  String _miId = '';

  String get _consulta => _busquedaController.text.trim();
  bool get _hayFiltros =>
      _consulta.isNotEmpty || _categoria != null || _tipo != _TipoReporte.todos;

  @override
  void initState() {
    super.initState();
    _cargar().then((_) => _iniciarNube());
  }

  @override
  void dispose() {
    _timerNube?.cancel();
    _busquedaController.dispose();
    _scrollInicio.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() { _cargando = true; _errorCarga = false; });
    try {
      final datos = await StorageService.cargar();
      if (!mounted) return;
      setState(() {
        _items..clear()..addAll(datos.items);
        _alertas..clear()..addAll(datos.alertas);
        _recuperado = datos.recuperado;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() { _errorCarga = true; _cargando = false; });
    }
  }

  Future<bool> _guardar({Item? nuevo}) {
    if (_errorCarga || _cargando) return Future.value(false);
    // Los avisos y una publicación nueva pueden guardarse al mismo tiempo.
    // Cada escritura toma los datos después de que termina la anterior.
    final guardado = _guardadoPendiente.then((_) async {
      final ok = await StorageService.guardar(
        [if (nuevo != null) nuevo, ..._items],
        _alertas,
      );
      if (mounted) {
        setState(() {
          if (nuevo == null || ok) _errorGuardado = !ok;
          if (ok) _recuperado = false;
          if (ok && nuevo != null) _items.insert(0, nuevo);
        });
      }
      if (ok) await _subirPendientes();
      return ok;
    });
    _guardadoPendiente = guardado;
    return guardado;
  }

  // ---------- Nube compartida (opcional: solo si hay claves de Supabase) ----------

  Future<void> _iniciarNube() async {
    if (!NubeService.disponible || !mounted) return;
    _miId = await NubeService.miId();
    await _sincronizar();
    if (!mounted) return;
    _timerNube?.cancel();
    _timerNube =
        Timer.periodic(const Duration(seconds: 5), (_) => _sincronizar());
  }

  /// Sube solo los reportes que cambiaron desde la última sincronización.
  Future<void> _subirPendientes() async {
    if (!NubeService.disponible) return;
    final cambios = <Item>[];
    final firmas = <String, String>{};
    for (final it in List.of(_items)) {
      final firma = jsonEncode(it.toJson());
      if (_subido[it.id] != firma) {
        cambios.add(it);
        firmas[it.id] = firma;
      }
    }
    if (cambios.isEmpty) return;
    if (await NubeService.subir(cambios)) _subido.addAll(firmas);
  }

  /// Baja lo que publicaron otros celulares y lo mezcla con lo local.
  Future<void> _sincronizar() async {
    if (!NubeService.disponible || _sincronizando || !mounted) return;
    if (_cargando || _errorCarga) return;
    _sincronizando = true;
    try {
      final remotos = await NubeService.traer();
      if (remotos == null || !mounted) return;
      var cambio = false;
      final avisos = <Alerta>[];
      for (final r in remotos) {
        final firmaRemota = jsonEncode(r.toJson());
        final i = _items.indexWhere((x) => x.id == r.id);
        if (i < 0) {
          _items.add(r);
          _subido[r.id] = firmaRemota;
          cambio = true;
          continue;
        }
        final local = _items[i];
        final firmaLocal = jsonEncode(local.toJson());
        if (firmaLocal == firmaRemota) {
          _subido[r.id] = firmaRemota;
          continue;
        }
        if (_subido[r.id] == firmaLocal) {
          // Yo no lo toqué: me quedo con la versión de la nube.
          if (local.autorId.isNotEmpty && local.autorId == _miId) {
            avisos.addAll(_avisosNuevos(local, r, remotos));
          }
          _items[i] = r;
        } else {
          // Cambió en los dos lados: se mezcla y se vuelve a subir.
          local.reclamado = local.reclamado || r.reclamado;
          final conocidas = local.coincidencias.map((c) => c.itemId).toSet();
          local.coincidencias = [
            ...local.coincidencias,
            ...r.coincidencias.where((c) => !conocidas.contains(c.itemId)),
          ];
        }
        _subido[r.id] = firmaRemota;
        cambio = true;
      }
      if (!mounted) return;
      if (cambio) {
        setState(() {
          _items.sort((a, b) => b.fecha.compareTo(a.fecha));
          _alertas.insertAll(0, avisos);
        });
        await _guardar(); // guarda en el teléfono y sube lo pendiente
      } else {
        await _subirPendientes();
      }
    } finally {
      _sincronizando = false;
    }
  }

  /// Avisos por coincidencias que otro celular encontró para MI reporte.
  List<Alerta> _avisosNuevos(Item mio, Item nueva, List<Item> todos) {
    final conocidas = mio.coincidencias.map((c) => c.itemId).toSet();
    final res = <Alerta>[];
    for (final c in nueva.coincidencias) {
      if (conocidas.contains(c.itemId) ||
          c.puntaje < MatchService.umbralAlerta) {
        continue;
      }
      final otro = todos.where((x) => x.id == c.itemId).firstOrNull;
      if (otro == null || otro.reclamado) continue;
      final mensaje = '"${nueva.titulo}" podría ser "${otro.titulo}"';
      final yaExiste =
          _alertas.any((a) => a.itemId == mio.id && a.mensaje == mensaje) ||
              res.any((a) => a.mensaje == mensaje);
      if (yaExiste) continue;
      res.add(Alerta(
        id: '${DateTime.now().microsecondsSinceEpoch}${res.length}',
        mensaje: mensaje,
        itemId: mio.id,
        puntaje: c.puntaje,
      ));
    }
    return res;
  }

  Item? _buscarItem(String id) => _items.where((i) => i.id == id).firstOrNull;

  Future<void> _publicar() async {
    FocusScope.of(context).unfocus();
    final nuevo = await Navigator.push<Item>(
      context,
      rutaSuave<Item>(
          PublishScreen(onGuardar: (item) => _guardar(nuevo: item))),
    );
    if (nuevo == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reporte publicado.')),
    );
    // Con la nube activa, primero traemos lo que publicaron los demás.
    if (NubeService.disponible) await _sincronizar();
    if (!mounted) return;
    await _buscarCoincidencias(nuevo);
  }

  Future<void> _buscarCoincidencias(Item nuevo) async {
    setState(() => _busquedasEnCurso++);
    List<Coincidencia> lista;
    try {
      lista = await MatchService.buscar(nuevo, List.of(_items));
    } catch (_) {
      lista = [];
    }
    if (!mounted) return;

    lista =
        lista.where((c) => _buscarItem(c.itemId)?.reclamado == false).toList();
    final mejor = lista.isEmpty ? null : _buscarItem(lista.first.itemId);
    setState(() {
      _busquedasEnCurso--;
      nuevo.coincidencias = lista;
      for (final c in lista) {
        final otro = _buscarItem(c.itemId)!;
        otro.coincidencias = [
          ...otro.coincidencias.where((x) => x.itemId != nuevo.id),
          Coincidencia(itemId: nuevo.id, puntaje: c.puntaje, motivo: c.motivo),
        ];
      }
      if (mejor != null && lista.first.puntaje >= MatchService.umbralAlerta) {
        _alertas.insert(
          0,
          Alerta(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            mensaje: '"${nuevo.titulo}" podría ser "${mejor.titulo}"',
            itemId: nuevo.id,
            puntaje: lista.first.puntaje,
          ),
        );
      }
    });
    if (mejor == null) return;
    await _guardar();
    if (!mounted || _tab != 0 || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    await _mostrarCoincidencia(nuevo, mejor, lista.first);
  }

  Future<void> _mostrarCoincidencia(
      Item nuevo, Item otro, Coincidencia c) async {
    final perdido = nuevo.encontrado ? otro : nuevo;
    final encontrado = nuevo.encontrado ? nuevo : otro;
    final ver = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Posible coincidencia'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ReporteComparado(item: perdido),
            const SizedBox(height: 12),
            ReporteComparado(item: encontrado),
            const SizedBox(height: 16),
            PistaCoincidencia(coincidencia: c),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(otro.encontrado ? 'Abrir encontrado' : 'Abrir perdido'),
          ),
        ],
      ),
    );
    if (mounted && ver == true) await _abrirDetalle(otro);
  }

  Future<void> _abrirDetalle(Item it) async {
    await Navigator.push(
      context,
      rutaSuave(DetalleScreen(item: it, todos: _items, onGuardar: () => _guardar())),
    );
    if (!mounted) return;
    setState(() {});
    await _guardar();
  }

  Future<void> _abrirAlertas() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AlertasScreen(alertas: _alertas, items: _items, onGuardar: () => _guardar()),
      ),
    );
    if (!mounted) return;
    setState(() {
      for (final a in _alertas) {
        a.leida = true;
      }
    });
    await _guardar();
  }

  void _limpiarFiltros() {
    FocusScope.of(context).unfocus();
    setState(() {
      _busquedaController.clear();
      _tipo = _TipoReporte.todos;
      _categoria = null;
    });
    if (_scrollInicio.hasClients) _scrollInicio.jumpTo(0);
  }

  Future<void> _elegirCategoria() async {
    FocusScope.of(context).unfocus();
    final seleccion = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Filtrar por categoría'),
        children: [
          for (final categoria in ['', ...categorias])
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              onPressed: () => Navigator.pop(context, categoria),
              child: Text(
                categoria.isEmpty ? 'Todas las categorías' : categoria,
                style: (categoria.isEmpty ? null : categoria) == _categoria
                    ? const TextStyle(fontWeight: FontWeight.bold)
                    : null,
              ),
            ),
        ],
      ),
    );
    if (!mounted || seleccion == null) return;
    setState(() => _categoria = seleccion.isEmpty ? null : seleccion);
  }

  Widget _barraSuperior() {
    final sinLeer = _alertas.where((a) => !a.leida).length;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: ucbDorado,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.travel_explore,
              size: 23, color: textoSobreDorado),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text('UCB Perdidos',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    )),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Avisos',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withAlpha(24),
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white60,
          ),
          icon: Badge(
            isLabelVisible: sinLeer > 0,
            label: Text('$sinLeer'),
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: _cargando || _errorCarga ? null : _abrirAlertas,
        ),
      ],
    );
  }

  Widget _cabecera() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ucbAzul, ucbAzulOscuro],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: ucbAzulOscuro.withAlpha(40),
            offset: const Offset(0, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -96,
            right: -45,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border:
                    Border.all(color: Colors.white.withAlpha(24), width: 22),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _barraSuperior(),
                const SizedBox(height: 10),
                TextField(
                  controller: _busquedaController,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Buscar un objeto',
                    hintText: 'Nombre, descripción o lugar',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _busquedaController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar búsqueda',
                            icon: const Icon(Icons.clear),
                            onPressed: () =>
                                setState(_busquedaController.clear),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumen() {
    final activos = _items.where((i) => !i.reclamado);
    final colores = Theme.of(context).colorScheme;
    return Tarjeta(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Resumen de reportes', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 8, children: [
          for (final dato in [
            ('Perdidos activos', activos.where((i) => !i.encontrado).length, Icons.search),
            ('Encontrados activos', activos.where((i) => i.encontrado).length, Icons.inventory_2_outlined),
            ('Reclamados', _items.where((i) => i.reclamado).length, Icons.check_circle_outline),
          ])
            Chip(avatar: Icon(dato.$3, size: 18, color: colores.primary),
              label: Text('${dato.$2} ${dato.$1}')),
        ]),
        const SizedBox(height: 4),
        Text(NubeService.disponible ? 'Sincronizado con la nube: lo ven todos los celulares' : 'Almacenamiento local en este dispositivo', style: Theme.of(context).textTheme.bodySmall),
      ],
    ));
  }

  Widget _filtros() {
    const etiquetas = ['Todos', 'Perdidos', 'Encontrados'];
    const iconos = [Icons.list, Icons.search, Icons.inventory_2_outlined];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final tipo in _TipoReporte.values)
              ChoiceChip(
                avatar: Icon(iconos[tipo.index],
                    size: 18, color: _tipo == tipo ? textoSobreDorado : null),
                label: Text(etiquetas[tipo.index]),
                selected: _tipo == tipo,
                showCheckmark: false,
                selectedColor: ucbDorado,
                labelStyle:
                    TextStyle(color: _tipo == tipo ? textoSobreDorado : null),
                onSelected: (_) => setState(() => _tipo = tipo),
              ),
          ],
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: _elegirCategoria,
          icon: const Icon(Icons.filter_list),
          label: Text(_categoria ?? 'Todas las categorías'),
        ),
      ],
    );
  }

  Widget _tarjeta(Item it, int i) {
    final tema = Theme.of(context);
    final colorSecundario = tema.colorScheme.onSurfaceVariant;
    return Entrada(
      key: ValueKey(it.id),
      indice: i,
      child: Tarjeta(
        onTap: () => _abrirDetalle(it),
        child: Row(
          children: [
            ItemImagen(item: it, width: 72, height: 72, radius: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EstadoChip(item: it),
                  const SizedBox(height: 4),
                  Text(it.titulo,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  if (it.lugar.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(it.lugar, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: colorSecundario)),
                  ],
                  const SizedBox(height: 2),
                  Text('${it.categoria} · ${tiempoRelativo(it.fecha)}',
                      style: tema.textTheme.bodySmall
                          ?.copyWith(color: colorSecundario)),
                  if (it.coincidencias.isNotEmpty && !it.reclamado)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        it.coincidencias.length == 1
                            ? '1 posible coincidencia'
                            : '${it.coincidencias.length} posibles coincidencias',
                        style: tema.textTheme.labelMedium
                            ?.copyWith(color: tema.colorScheme.primary),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: colorSecundario, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _vacio() {
    final tema = Theme.of(context);
    return Tarjeta(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconoDestacado(
              _hayFiltros ? Icons.search_off : Icons.inventory_2_outlined),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              _hayFiltros ? 'No hay resultados' : 'Todavía no hay reportes',
              style: tema.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _hayFiltros
                ? 'Ningún reporte coincide con la búsqueda y los filtros actuales.'
                : 'Publicá el primer reporte de un objeto perdido o encontrado.',
          ),
          if (_hayFiltros) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _limpiarFiltros,
              child: const Text('Limpiar filtros'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _inicio(int coincidencias) {
    final base = _items.where((i) => switch (_tipo) {
          _TipoReporte.todos => true,
          _TipoReporte.perdidos => !i.encontrado,
          _TipoReporte.encontrados => i.encontrado,
        });
    final lista =
        BusquedaService.buscar(base.toList(), _consulta, categoria: _categoria);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: anchoContenido),
          child: ListView(
            controller: _scrollInicio,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              _cabecera(),
              const SizedBox(height: 12),
              if (!_cargando && !_errorCarga) _resumen(),
              if (_errorCarga || _errorGuardado || _recuperado)
                Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_errorCarga ? 'No se pudieron cargar los reportes. No se sobrescribirán los datos.' :
                    _errorGuardado ? 'No se guardaron todos los cambios. Reintenta.' :
                    'Se recuperó una copia anterior. Puede faltar el último cambio.'),
                  if (_errorCarga || _errorGuardado) TextButton(
                    onPressed: _errorCarga ? _cargar : () async { await _guardar(); },
                    child: const Text('Reintentar')),
                ])),
              _filtros(),
              if (OcrService.disponible || coincidencias > 0)
                Wrap(
                  spacing: 8,
                  children: [
                    if (OcrService.disponible)
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ReconocerTextoScreen()),
                        ),
                        icon: const Icon(Icons.text_fields),
                        label: const Text('Reconocer texto'),
                      ),
                    if (coincidencias > 0)
                      TextButton.icon(
                        onPressed: () => setState(() => _tab = 1),
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: Text(coincidencias == 1
                            ? 'Revisar 1 coincidencia'
                            : 'Revisar $coincidencias coincidencias'),
                      ),
                  ],
                ),
              if (_busquedasEnCurso > 0) ...[
                const SizedBox(height: 6),
                const LinearProgressIndicator(
                    semanticsLabel: 'Buscando coincidencias'),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(_hayFiltros ? 'Resultados' : 'Reportes',
                      style: Theme.of(context).textTheme.titleLarge),
                  if (!_cargando && lista.isNotEmpty)
                    Text(
                      lista.length == 1
                          ? '1 reporte'
                          : '${lista.length} reportes',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (_cargando)
                const LinearProgressIndicator(
                    semanticsLabel: 'Cargando reportes')
              else if (_errorCarga)
                const SizedBox.shrink()
              else if (lista.isEmpty)
                _vacio()
              else
                for (var i = 0; i < lista.length; i++) _tarjeta(lista[i], i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagina(int coincidencias) {
    switch (_tab) {
      case 1:
        return CoincidenciasScreen(items: _items, onAbrir: _abrirDetalle);
      case 2:
        return const PerfilScreen();
      default:
        return _inicio(coincidencias);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coincidencias = ParCoincidencia.calcular(_items).length;
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(key: ValueKey(_tab), child: _pagina(coincidencias)),
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _cargando || _errorCarga ? null : _publicar,
              icon: const Icon(Icons.add),
              label: const Text('Publicar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Inicio'),
          NavigationDestination(
              icon: Badge(
                isLabelVisible: coincidencias > 0,
                label: Text('$coincidencias'),
                child: const Icon(Icons.auto_awesome_outlined),
              ),
              selectedIcon: const Icon(Icons.auto_awesome),
              label: 'Coincidencias'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil'),
        ],
      ),
    );
  }
}
