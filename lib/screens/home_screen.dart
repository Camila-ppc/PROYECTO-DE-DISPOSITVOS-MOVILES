import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../providers/alertas_provider.dart';
import '../providers/coincidencias_provider.dart';
import '../providers/filtros_provider.dart';
import '../providers/navegacion_provider.dart';
import '../providers/reportes_provider.dart';
import '../providers/servicios_provider.dart';
import '../providers/sincronizacion_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/pista_coincidencia.dart';
import '../widgets/inicio/acciones_rapidas.dart';
import '../widgets/inicio/cabecera.dart';
import '../widgets/inicio/estado_vacio.dart';
import '../widgets/inicio/filtros_barra.dart';
import '../widgets/inicio/resumen_card.dart';
import '../widgets/inicio/tarjeta_reporte.dart';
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

  Future<void> _publicar([bool? encontrado]) async {
    FocusScope.of(context).unfocus();
    final id = await Navigator.push(
      context,
      rutaSuave<String>(PublishScreen(encontrado: encontrado)),
    );
    if (id == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Reporte publicado.')));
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
    Item nuevo,
    Item otro,
    Coincidencia c,
  ) async {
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
      context,
      MaterialPageRoute(builder: (_) => const AlertasScreen()),
    );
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

  Widget _inicio(int coincidencias) {
    final (cargando, errorCarga, errorGuardado, recuperado) = ref.watch(
      reportesProvider.select(
        (d) => (
          d.isLoading,
          d.hasError,
          d.value?.errorGuardado ?? false,
          d.value?.recuperado ?? false,
        ),
      ),
    );
    final hayFiltros = ref.watch(filtrosProvider).activos;
    final lista = ref.watch(filtradosProvider);
    final ocrDisponible = ref.watch(ocrDisponibleProvider);
    final buscando = ref.watch(
      busquedasProvider.select((ids) => ids.isNotEmpty),
    );
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: anchoContenido),
          child: RefreshIndicator(
            onRefresh: () =>
                ref.read(sincronizacionProvider.notifier).sincronizar(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              controller: _scrollInicio,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Cabecera(
                  controlador: _busquedaController,
                  onAvisos: _abrirAlertas,
                ),
                const SizedBox(height: 12),
                AccionesRapidas(
                  onElegir: cargando || errorCarga ? null : _publicar,
                ),
                if (!cargando && !errorCarga) const ResumenCard(),
                if (errorCarga || errorGuardado || recuperado)
                  Tarjeta(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          errorCarga
                              ? 'No se pudieron cargar los reportes. No se sobrescribirán los datos.'
                              : errorGuardado
                                  ? 'No se guardaron todos los cambios. Reintenta.'
                                  : 'Se recuperó una copia anterior. Puede faltar el último cambio.',
                        ),
                        if (errorCarga || errorGuardado)
                          TextButton(
                            onPressed: errorCarga
                                ? () => ref.invalidate(reportesProvider)
                                : ref
                                    .read(reportesProvider.notifier)
                                    .reintentar,
                            child: const Text('Reintentar'),
                          ),
                      ],
                    ),
                  ),
                FiltrosBarra(onCategoria: _elegirCategoria),
                if (ocrDisponible || coincidencias > 0)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (ocrDisponible)
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReconocerTextoScreen(),
                            ),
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
                          label: Text(
                            coincidencias == 1
                                ? 'Revisar 1 coincidencia'
                                : 'Revisar $coincidencias coincidencias',
                          ),
                        ),
                    ],
                  ),
                if (buscando) ...[
                  const SizedBox(height: 6),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Buscando coincidencias',
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      hayFiltros ? 'Resultados' : 'Reportes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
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
                    semanticsLabel: 'Cargando reportes',
                  )
                else if (errorCarga)
                  const SizedBox.shrink()
                else if (lista.isEmpty)
                  EstadoVacio(
                    hayFiltros: hayFiltros,
                    onLimpiar: _limpiarFiltros,
                  )
                else
                  for (var i = 0; i < lista.length; i++)
                    TarjetaReporte(
                      key: ValueKey(lista[i].id),
                      item: lista[i],
                      indice: i,
                      onTap: () => _abrirDetalle(lista[i]),
                    ),
              ],
            ),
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
    ref.listen(reportesProvider, (anterior, actual) {
      final antes = anterior?.value;
      final ahora = actual.value;
      if (antes == null ||
          ahora == null ||
          ahora.alertas.length <= antes.alertas.length ||
          ref.read(busquedasProvider).isNotEmpty ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nueva coincidencia: ${ahora.alertas.first.mensaje}'),
          action: SnackBarAction(label: 'Ver', onPressed: _abrirAlertas),
        ),
      );
    });
    final tab = ref.watch(navegacionProvider);
    final disponible = ref.watch(
      reportesProvider.select((d) => d.hasValue && !d.isLoading),
    );
    final coincidencias = ref.watch(
      coincidenciasProvider.select((pares) => pares.length),
    );
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(
          key: ValueKey(tab),
          child: _pagina(tab, coincidencias),
        ),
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
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: coincidencias > 0,
              label: Text('$coincidencias'),
              child: const Icon(Icons.auto_awesome_outlined),
            ),
            selectedIcon: const Icon(Icons.auto_awesome),
            label: 'Coincidencias',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
