import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/tiempo.dart';
import '../providers/alertas_provider.dart';
import '../providers/coincidencias_provider.dart';
import '../providers/filtros_provider.dart';
import '../providers/navegacion_provider.dart';
import '../providers/reportes_provider.dart';
import '../providers/servicios_provider.dart';
import '../providers/sincronizacion_provider.dart';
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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _busquedaController = TextEditingController();
  final _scrollInicio = ScrollController();

  @override
  void initState() {
    super.initState();
    _busquedaController.text = ref.read(filtrosProvider).texto;
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    _scrollInicio.dispose();
    super.dispose();
  }

  Future<void> _publicar() async {
    FocusScope.of(context).unfocus();
    final id =
        await Navigator.push(context, rutaSuave<String>(const PublishScreen()));
    if (id == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Reporte publicado.')),
    );
    final mejor = await ref.read(busquedasProvider.notifier).buscar(id);
    if (!mounted ||
        mejor == null ||
        ref.read(navegacionProvider) != 0 ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final items = ref.read(porIdProvider);
    final nuevo = items[id];
    final otro = items[mejor.itemId];
    if (nuevo != null && otro != null && !nuevo.reclamado && !otro.reclamado) {
      await _mostrarCoincidencia(nuevo, otro, mejor);
    }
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
    await Navigator.push(context, rutaSuave(DetalleScreen(itemId: it.id)));
  }

  Future<void> _abrirAlertas() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AlertasScreen()));
    if (mounted) await ref.read(marcarLeidasProvider)();
  }

  void _limpiarFiltros() {
    FocusScope.of(context).unfocus();
    _busquedaController.clear();
    ref.read(filtrosProvider.notifier).limpiar();
    if (_scrollInicio.hasClients) _scrollInicio.jumpTo(0);
  }

  Future<void> _elegirCategoria() async {
    FocusScope.of(context).unfocus();
    final actual = ref.read(filtrosProvider).categoria;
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
                style: (categoria.isEmpty ? null : categoria) == actual
                    ? const TextStyle(fontWeight: FontWeight.bold)
                    : null,
              ),
            ),
        ],
      ),
    );
    if (!mounted || seleccion == null) return;
    ref
        .read(filtrosProvider.notifier)
        .categoria(seleccion.isEmpty ? null : seleccion);
  }

  Widget _barraSuperior() {
    final disponible =
        ref.watch(reportesProvider.select((d) => d.hasValue && !d.isLoading));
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
          icon: Consumer(
            builder: (_, ref, icono) {
              final sinLeer = ref.watch(pendientesProvider);
              return Badge(
                isLabelVisible: sinLeer > 0,
                label: Text('$sinLeer'),
                child: icono,
              );
            },
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: disponible ? _abrirAlertas : null,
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
                  onChanged: ref.read(filtrosProvider.notifier).buscar,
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
                            onPressed: () {
                              _busquedaController.clear();
                              ref.read(filtrosProvider.notifier).buscar('');
                            },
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
    final resumen = ref.watch(resumenProvider);
    final colores = Theme.of(context).colorScheme;
    return Tarjeta(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Resumen de reportes',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 8, children: [
          for (final dato in [
            ('Perdidos activos', resumen.perdidos, Icons.search),
            (
              'Encontrados activos',
              resumen.encontrados,
              Icons.inventory_2_outlined
            ),
            ('Reclamados', resumen.reclamados, Icons.check_circle_outline),
          ])
            Chip(
                avatar: Icon(dato.$3, size: 18, color: colores.primary),
                label: Text('${dato.$2} ${dato.$1}')),
        ]),
        const SizedBox(height: 4),
        Text(
            switch (ref.watch(sincronizacionProvider)) {
              EstadoNube.local => 'Almacenamiento local en este dispositivo',
              EstadoNube.conectando => 'Consultando los reportes de Supabase…',
              EstadoNube.sincronizado =>
                'Sincronizado con la nube: lo ven todos los celulares',
              EstadoNube.errorDescarga =>
                'No se pudo consultar Supabase. Se reintentará automáticamente.',
              EstadoNube.pendiente =>
                'Hay cambios pendientes de sincronización.',
            },
            style: Theme.of(context).textTheme.bodySmall),
      ],
    ));
  }

  Widget _filtros() {
    final filtros = ref.watch(filtrosProvider);
    const etiquetas = ['Todos', 'Perdidos', 'Encontrados'];
    const iconos = [Icons.list, Icons.search, Icons.inventory_2_outlined];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final tipo in TipoReporte.values)
              ChoiceChip(
                avatar: Icon(iconos[tipo.index],
                    size: 18,
                    color: filtros.tipo == tipo ? textoSobreDorado : null),
                label: Text(etiquetas[tipo.index]),
                selected: filtros.tipo == tipo,
                showCheckmark: false,
                selectedColor: ucbDorado,
                labelStyle: TextStyle(
                    color: filtros.tipo == tipo ? textoSobreDorado : null),
                onSelected: (_) =>
                    ref.read(filtrosProvider.notifier).tipo(tipo),
              ),
          ],
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: _elegirCategoria,
          icon: const Icon(Icons.filter_list),
          label: Text(filtros.categoria ?? 'Todas las categorías'),
        ),
      ],
    );
  }

  Widget _tarjeta(Item it, int i) {
    final tema = Theme.of(context);
    final cantidad = ref.watch(relacionadasProvider(it.id)).length;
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tema.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  if (it.lugar.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(it.lugar,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colorSecundario)),
                  ],
                  const SizedBox(height: 2),
                  Text('${it.categoria} · ${tiempoRelativo(it.fecha)}',
                      style: tema.textTheme.bodySmall
                          ?.copyWith(color: colorSecundario)),
                  if (cantidad > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        cantidad == 1
                            ? '1 posible coincidencia'
                            : '$cantidad posibles coincidencias',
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

  Widget _vacio(bool hayFiltros) {
    final tema = Theme.of(context);
    final (titulo, mensaje) = switch (ref.watch(sincronizacionProvider)) {
      _ when hayFiltros => (
          'No hay resultados',
          'Ningún reporte coincide con la búsqueda y los filtros actuales.'
        ),
      EstadoNube.local => (
          'No hay reportes en este teléfono',
          'Esta versión funciona en modo local. Los reportes de Supabase no se descargan.'
        ),
      EstadoNube.conectando => (
          'Consultando reportes…',
          'Esperando la primera descarga de Supabase.'
        ),
      EstadoNube.errorDescarga => (
          'No se pudieron descargar los reportes',
          'Revisá tu conexión y la configuración de Supabase.'
        ),
      _ => (
          'Todavía no hay reportes',
          'Publicá el primer reporte de un objeto perdido o encontrado.'
        ),
    };
    return Tarjeta(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconoDestacado(
              hayFiltros ? Icons.search_off : Icons.inventory_2_outlined),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              titulo,
              style: tema.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 4),
          Text(mensaje),
          if (hayFiltros) ...[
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
    final (cargando, errorCarga, errorGuardado, recuperado) = ref.watch(
      reportesProvider.select((d) => (
            d.isLoading,
            d.hasError,
            d.value?.errorGuardado ?? false,
            d.value?.recuperado ?? false
          )),
    );
    final hayFiltros = ref.watch(filtrosProvider).activos;
    final lista = ref.watch(filtradosProvider);
    final ocrDisponible = ref.watch(ocrDisponibleProvider);
    final buscando =
        ref.watch(busquedasProvider.select((ids) => ids.isNotEmpty));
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
              if (!cargando && !errorCarga) _resumen(),
              if (errorCarga || errorGuardado || recuperado)
                Tarjeta(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(errorCarga
                          ? 'No se pudieron cargar los reportes. No se sobrescribirán los datos.'
                          : errorGuardado
                              ? 'No se guardaron todos los cambios. Reintenta.'
                              : 'Se recuperó una copia anterior. Puede faltar el último cambio.'),
                      if (errorCarga || errorGuardado)
                        TextButton(
                            onPressed: errorCarga
                                ? () => ref.invalidate(reportesProvider)
                                : ref
                                    .read(reportesProvider.notifier)
                                    .reintentar,
                            child: const Text('Reintentar')),
                    ])),
              _filtros(),
              if (ocrDisponible || coincidencias > 0)
                Wrap(
                  spacing: 8,
                  children: [
                    if (ocrDisponible)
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
                        onPressed: () => ref
                            .read(navegacionProvider.notifier)
                            .seleccionar(1),
                        icon: const Icon(Icons.auto_awesome_outlined),
                        label: Text(coincidencias == 1
                            ? 'Revisar 1 coincidencia'
                            : 'Revisar $coincidencias coincidencias'),
                      ),
                  ],
                ),
              if (buscando) ...[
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
                  Text(hayFiltros ? 'Resultados' : 'Reportes',
                      style: Theme.of(context).textTheme.titleLarge),
                  if (!cargando && lista.isNotEmpty)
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
              if (cargando)
                const LinearProgressIndicator(
                    semanticsLabel: 'Cargando reportes')
              else if (errorCarga)
                const SizedBox.shrink()
              else if (lista.isEmpty)
                _vacio(hayFiltros)
              else
                for (var i = 0; i < lista.length; i++) _tarjeta(lista[i], i),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagina(int tab, int coincidencias) {
    switch (tab) {
      case 1:
        return const CoincidenciasScreen();
      case 2:
        return const PerfilScreen();
      default:
        return _inicio(coincidencias);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(sincronizacionProvider.notifier);
    final tab = ref.watch(navegacionProvider);
    final disponible =
        ref.watch(reportesProvider.select((d) => d.hasValue && !d.isLoading));
    final coincidencias =
        ref.watch(coincidenciasProvider.select((pares) => pares.length));
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(
            key: ValueKey(tab), child: _pagina(tab, coincidencias)),
      ),
      floatingActionButton: tab == 0
          ? FloatingActionButton.extended(
              onPressed: disponible ? _publicar : null,
              icon: const Icon(Icons.add),
              label: const Text('Publicar'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected:
            ref.read(navegacionProvider.notifier).seleccionar,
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
