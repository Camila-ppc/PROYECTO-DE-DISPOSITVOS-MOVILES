import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/core/utils/tiempo.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/providers/coincidencias_provider.dart';
import 'package:ucb_perdidos/widgets/animados.dart';
import 'package:ucb_perdidos/widgets/estado_chip.dart';
import 'package:ucb_perdidos/widgets/item_imagen.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class TarjetaReporte extends ConsumerWidget {
  final Item item;
  final int indice;
  final VoidCallback onTap;

  const TarjetaReporte({
    super.key,
    required this.item,
    this.indice = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final it = item;
    final tema = Theme.of(context);
    final cantidad = ref.watch(relacionadasProvider(it.id)).length;
    final colorSecundario = tema.colorScheme.onSurfaceVariant;
    return Entrada(
      indice: indice,
      child: Tarjeta(
        onTap: onTap,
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
                  Text(
                    it.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: tema.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (it.lugar.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      it.lugar,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colorSecundario),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    '${it.categoria} · ${tiempoRelativo(it.fecha)}',
                    style: tema.textTheme.bodySmall?.copyWith(
                      color: colorSecundario,
                    ),
                  ),
                  if (cantidad > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        cantidad == 1
                            ? '1 posible coincidencia'
                            : '$cantidad posibles coincidencias',
                        style: tema.textTheme.labelMedium?.copyWith(
                          color: tema.colorScheme.primary,
                        ),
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
}
