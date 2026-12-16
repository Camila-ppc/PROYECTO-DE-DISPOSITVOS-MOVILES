import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/sincronizacion_provider.dart';
import 'package:ucb_perdidos/widgets/icono_destacado.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class EstadoVacio extends ConsumerWidget {
  final bool hayFiltros;
  final VoidCallback onLimpiar;

  const EstadoVacio({
    super.key,
    required this.hayFiltros,
    required this.onLimpiar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final (titulo, mensaje) = switch (ref.watch(sincronizacionProvider)) {
      _ when hayFiltros => (
          'No hay resultados',
          'Ningún reporte coincide con la búsqueda y los filtros actuales.',
        ),
      EstadoNube.local => (
          'No hay reportes en este teléfono',
          'Esta versión funciona en modo local. Los reportes de Supabase no se descargan.',
        ),
      EstadoNube.conectando => (
          'Consultando reportes…',
          'Esperando la primera descarga de Supabase.',
        ),
      EstadoNube.errorDescarga => (
          'No se pudieron descargar los reportes',
          'Revisá tu conexión y la configuración de Supabase.',
        ),
      _ => (
          'Todavía no hay reportes',
          'Publicá el primer reporte de un objeto perdido o encontrado.',
        ),
    };
    return Tarjeta(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconoDestacado(
            hayFiltros ? Icons.search_off : Icons.inventory_2_outlined,
          ),
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(titulo, style: tema.textTheme.titleMedium),
          ),
          const SizedBox(height: 4),
          Text(mensaje),
          if (hayFiltros) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onLimpiar,
              child: const Text('Limpiar filtros'),
            ),
          ],
        ],
      ),
    );
  }
}
