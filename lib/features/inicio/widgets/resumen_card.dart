import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/features/inicio/widgets/barra_nube.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class ResumenCard extends ConsumerWidget {
  const ResumenCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resumen = ref.watch(resumenProvider);
    final colores = Theme.of(context).colorScheme;
    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen de reportes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final dato in [
                ('Perdidos activos', resumen.perdidos, Icons.search),
                (
                  'Encontrados activos',
                  resumen.encontrados,
                  Icons.inventory_2_outlined,
                ),
                ('Reclamados', resumen.reclamados, Icons.check_circle_outline),
              ])
                Chip(
                  avatar: Icon(dato.$3, size: 18, color: colores.primary),
                  label: Text('${dato.$2} ${dato.$1}'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const BarraNube(),
        ],
      ),
    );
  }
}
