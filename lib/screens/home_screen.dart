import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import '../models/alerta.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/tiempo.dart';
import '../services/busqueda_service.dart';
import '../services/match_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/estado_chip.dart';
import '../widgets/item_imagen.dart';
import '../widgets/tarjeta.dart';
import 'alertas_screen.dart';
import 'coincidencias_screen.dart';
import 'detalle_screen.dart';
import 'perfil_screen.dart';
import 'publish_screen.dart';
import 'puntos_screen.dart';
import 'reconocer_texto_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Item> _items = [];
  final List<Alerta> _alertas = [];
  final TextEditingController _busquedaController = TextEditingController();
  String _consulta = '';
  String? _categoria; // null = todas
  int _segmento = 0; // 0 todos, 1 perdidos, 2 encontrados
  bool _buscando = false;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  // ---------------- lógica (la tuya, sin cambios) ----------------

  Future<void> _cargar() async {
    final datos = await StorageService.cargar();
    if (!mounted) return;
    setState(() {
      _items
        ..clear()
        ..addAll(datos.items);
      _alertas
        ..clear()
        ..addAll(datos.alertas);
    });
  }

  Future<void> _guardar() => StorageService.guardar(_items, _alertas);

  Item? _buscarItem(String id) => _items.where((i) => i.id == id).firstOrNull;

  Future<void> _publicar() async {
    final nuevo = await Navigator.push<Item>(
      context,
      rutaSuave<Item>(const PublishScreen()),
    );
    if (nuevo == null || !mounted) return;
    setState(() => _items.insert(0, nuevo));
    await _guardar();
    await _buscarCoincidencias(nuevo);
  }

  /// La IA compara el objeto nuevo con los del tipo contrario.
  Future<void> _buscarCoincidencias(Item nuevo) async {
    setState(() => _buscando = true);
    List<Coincidencia> lista;
    try {
      lista = await MatchService.buscar(nuevo, _items);
    } catch (_) {
      lista = [];
    }
    if (!mounted) return;

    final mejor = lista.isEmpty ? null : _buscarItem(lista.first.itemId);
    setState(() {
      _buscando = false;
      nuevo.coincidencias = lista;
      // La coincidencia también se guarda del otro lado.
      for (final c in lista) {
        final otro = _buscarItem(c.itemId);
        if (otro == null) continue;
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
    await _guardar();
    if (mejor != null) await _mostrarCoincidencia(mejor, lista.first);
  }

  Future<void> _mostrarCoincidencia(Item otro, Coincidencia c) async {
    if (!mounted) return;
    final ver = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.auto_awesome),
        title: const Text('¡Posible coincidencia!'),
        content: Text(
          '"${otro.titulo}" · ${c.puntaje}% de coincidencia'
          '${c.motivo.isEmpty ? '' : '\n${c.motivo}'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ver'),
          ),
        ],
      ),
    );
    if (ver == true) await _abrirDetalle(otro);
  }

  Future<void> _abrirDetalle(Item it) async {
    await Navigator.push(
      context,
      rutaSuave(DetalleScreen(item: it, todos: _items)),
    );
    if (!mounted) return;
    setState(() {}); // por si lo reclamaron
    await _guardar();
  }

  Future<void> _abrirAlertas() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AlertasScreen(alertas: _alertas, items: _items),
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

  // ---------------- diseño ----------------

  String _saludo() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  Widget _stat(String label, int valor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(30),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            ContadorAnimado(
              valor: valor,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _cabecera(int coincidencias) {
    final perdidos = _items.where((i) => !i.encontrado && !i.reclamado).length;
    final encontrados = _items.where((i) => i.encontrado && !i.reclamado).length;
    final reclamados = _items.where((i) => i.reclamado).length;

    return Container(
      padding: const EdgeInsets.all(20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ucbAzul, ucbAzulOscuro],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: ucbAzul.withAlpha(80),
              blurRadius: 20,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -10,
            top: -10,
            child: Icon(Icons.travel_explore,
                size: 110, color: Colors.white.withAlpha(25)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_saludo()} 👋',
                  style: const TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 4),
              const Text('¿Perdiste o encontraste algo?',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _stat('Perdidos', perdidos),
                  const SizedBox(width: 8),
                  _stat('Encontrados', encontrados),
                  const SizedBox(width: 8),
                  _stat('Reclamados', reclamados),
                ],
              ),
              if (coincidencias > 0) ...[
                const SizedBox(height: 16),
                Material(
                  color: ucbDorado,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _tab = 1),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome,
                              color: textoSobreDorado),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              coincidencias == 1
                                  ? '1 posible coincidencia detectada'
                                  : '$coincidencias posibles coincidencias detectadas',
                              style: const TextStyle(
                                  color: textoSobreDorado,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Icon(Icons.chevron_right,
                              color: textoSobreDorado),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _barraSuperior() {
    final sinLeer = _alertas.where((a) => !a.leida).length;
    return Row(
      children: [
        const Expanded(
          child: Text('UCB Perdidos',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ),
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          IconButton(
            tooltip: 'Reconocer texto',
            icon: const Icon(Icons.text_fields),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReconocerTextoScreen()),
            ),
          ),
        IconButton(
          tooltip: 'Avisos',
          icon: Badge(
            isLabelVisible: sinLeer > 0,
            label: Text('$sinLeer'),
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: _abrirAlertas,
        ),
      ],
    );
  }

  Widget _chips() {
    final nombres = <String?>[null, ...categorias];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: nombres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final n = nombres[i];
          final sel = _categoria == n;
          return ChoiceChip(
            label: Text(n ?? 'Todas'),
            avatar: n == null
                ? null
                : Icon(iconoCategoria(n),
                    size: 18, color: sel ? textoSobreDorado : null),
            selected: sel,
            showCheckmark: false,
            selectedColor: ucbDorado,
            labelStyle: TextStyle(
              color: sel ? textoSobreDorado : null,
              fontWeight: sel ? FontWeight.bold : FontWeight.normal,
            ),
            onSelected: (_) => setState(() => _categoria = n),
          );
        },
      ),
    );
  }

  Widget _recientes(List<Item> recientes) {
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: recientes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final it = recientes[i];
          return Entrada(
            indice: i,
            child: GestureDetector(
              onTap: () => _abrirDetalle(it),
              child: SizedBox(
                width: 130,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ItemImagen(item: it, width: 130, height: 100, radius: 16),
                    const SizedBox(height: 6),
                    Text(it.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(tiempoRelativo(it.fecha),
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withAlpha(150))),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tarjeta(Item it, int i) {
    final c = Theme.of(context).colorScheme;
    return Entrada(
      key: ValueKey(it.id),
      indice: i,
      child: Tarjeta(
        onTap: () => _abrirDetalle(it),
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            ItemImagen(item: it, width: 72, height: 72),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(it.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(iconoCategoria(it.categoria),
                          size: 14, color: c.primary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          it.lugar.isEmpty
                              ? it.categoria
                              : '${it.categoria} · ${it.lugar}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13, color: c.onSurface.withAlpha(170)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      EstadoChip(item: it),
                      const SizedBox(width: 8),
                      Text(tiempoRelativo(it.fecha),
                          style: TextStyle(
                              fontSize: 12, color: c.onSurface.withAlpha(150))),
                    ],
                  ),
                  if (it.coincidencias.isNotEmpty && !it.reclamado) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: ucbDorado.withAlpha(70),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '${it.coincidencias.length} posible'
                            '${it.coincidencias.length == 1 ? '' : 's'} '
                            'coincidencia${it.coincidencias.length == 1 ? '' : 's'}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vacio() {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 56, color: c.primary.withAlpha(120)),
          const SizedBox(height: 8),
          Text(
            _items.isEmpty
                ? 'Todavía no hay reportes 👀\nPublicá lo que perdiste o encontraste.'
                : 'No hay reportes con ese filtro 👀',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _inicio(int coincidencias) {
    final titulo = Theme.of(context)
        .textTheme
        .titleMedium
        ?.copyWith(fontWeight: FontWeight.bold);

    final base = _items.where((i) {
      if (_segmento == 1) return !i.encontrado;
      if (_segmento == 2) return i.encontrado;
      return true;
    }).toList();
    final lista =
        BusquedaService.buscar(base, _consulta, categoria: _categoria);
    final recientes =
        _items.where((i) => i.encontrado && !i.reclamado).take(8).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          _barraSuperior(),
          SizedBox(
            height: 6,
            child: _buscando
                ? const LinearProgressIndicator(
                    semanticsLabel: 'Buscando coincidencias con IA')
                : null,
          ),
          const SizedBox(height: 6),
          Entrada(child: _cabecera(coincidencias)),
          const SizedBox(height: 16),
          TextField(
            controller: _busquedaController,
            onChanged: (texto) => setState(() => _consulta = texto),
            decoration: InputDecoration(
              hintText: 'Buscar por objeto, descripción o lugar',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _consulta.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _busquedaController.clear();
                        setState(() => _consulta = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          _chips(),
          if (recientes.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Recientemente encontrados', style: titulo),
            const SizedBox(height: 10),
            _recientes(recientes),
          ],
          const SizedBox(height: 20),
          Text('Reportes', style: titulo),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('Todos')),
              ButtonSegment(value: 1, label: Text('Perdidos')),
              ButtonSegment(value: 2, label: Text('Encontrados')),
            ],
            selected: {_segmento},
            onSelectionChanged: (s) => setState(() => _segmento = s.first),
          ),
          const SizedBox(height: 12),
          if (lista.isEmpty)
            _vacio()
          else
            for (var i = 0; i < lista.length; i++) _tarjeta(lista[i], i),
        ],
      ),
    );
  }

  Widget _pagina(int coincidencias) {
    switch (_tab) {
      case 1:
        return CoincidenciasScreen(items: _items, onAbrir: _abrirDetalle);
      case 2:
        return const PuntosScreen();
      case 3:
        return PerfilScreen(items: _items);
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
              onPressed: _publicar,
              icon: const Icon(Icons.add_a_photo_outlined),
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
              icon: Icon(Icons.qr_code_2), label: 'Puntos QR'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Perfil'),
        ],
      ),
    );
  }
}
