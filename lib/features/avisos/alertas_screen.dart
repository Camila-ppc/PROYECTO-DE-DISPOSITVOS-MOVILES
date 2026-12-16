import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/alertas_provider.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/features/detalle/detalle_screen.dart';

/// Avisos de posibles coincidencias entre reportes.
class AlertasScreen extends ConsumerWidget {
  const AlertasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertas = ref.watch(alertasProvider);
    final items = ref.watch(porIdProvider);
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: alertas.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Acá vas a ver los avisos de posibles coincidencias.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: alertas.length,
              itemBuilder: (_, i) {
                final a = alertas[i];
                final item = items[a.itemId];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: esquema.outlineVariant),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.auto_awesome_outlined),
                    title: Text(a.mensaje),
                    subtitle: Text(
                      '${a.puntaje}% de similitud · ${a.fecha.day}/${a.fecha.month}/${a.fecha.year}',
                    ),
                    trailing:
                        item == null ? null : const Icon(Icons.chevron_right),
                    onTap: item == null
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetalleScreen(itemId: a.itemId),
                              ),
                            ),
                  ),
                );
              },
            ),
    );
  }
}
