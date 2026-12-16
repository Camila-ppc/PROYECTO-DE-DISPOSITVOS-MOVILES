import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/sincronizacion_provider.dart';

/// Estado de la sincronización, con botón para sincronizar al momento.
class BarraNube extends ConsumerWidget {
  const BarraNube({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(sincronizacionProvider);
    final (icono, texto) = switch (estado) {
      EstadoNube.local => (
          Icons.phone_android,
          'Guardado solo en este teléfono',
        ),
      EstadoNube.conectando => (Icons.cloud_sync_outlined, 'Conectando…'),
      EstadoNube.sincronizado => (
          Icons.cloud_done_outlined,
          'Sincronizado con todos los celulares',
        ),
      EstadoNube.errorDescarga => (
          Icons.cloud_off_outlined,
          'No se pudo consultar Supabase. Se reintentará solo.',
        ),
      EstadoNube.pendiente => (
          Icons.cloud_upload_outlined,
          'Hay cambios por subir',
        ),
    };
    return Row(
      children: [
        Icon(icono, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Text(texto, style: Theme.of(context).textTheme.bodySmall),
        ),
        if (estado != EstadoNube.local)
          TextButton(
            onPressed: ref.read(sincronizacionProvider.notifier).sincronizar,
            child: const Text('Sincronizar'),
          ),
      ],
    );
  }
}
