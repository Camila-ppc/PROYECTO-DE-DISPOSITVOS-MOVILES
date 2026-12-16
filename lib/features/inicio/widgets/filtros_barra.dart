import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/providers/filtros_provider.dart';

class FiltrosBarra extends ConsumerWidget {
  final VoidCallback onCategoria;

  const FiltrosBarra({super.key, required this.onCategoria});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                avatar: Icon(
                  iconos[tipo.index],
                  size: 18,
                  color: filtros.tipo == tipo ? textoSobreDorado : null,
                ),
                label: Text(etiquetas[tipo.index]),
                selected: filtros.tipo == tipo,
                showCheckmark: false,
                selectedColor: ucbDorado,
                labelStyle: TextStyle(
                  color: filtros.tipo == tipo ? textoSobreDorado : null,
                ),
                onSelected: (_) =>
                    ref.read(filtrosProvider.notifier).tipo(tipo),
              ),
          ],
        ),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: onCategoria,
          icon: const Icon(Icons.filter_list),
          label: Text(filtros.categoria ?? 'Todas las categorías'),
        ),
      ],
    );
  }
}
