import 'package:flutter/material.dart';
import 'package:ucb_perdidos/models/categorias.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/widgets/foto.dart';

/// Foto del objeto; si no tiene, muestra el ícono de su categoría.
class ItemImagen extends StatelessWidget {
  final Item item;
  final double? width;
  final double? height;
  final double radius;

  const ItemImagen({
    super.key,
    required this.item,
    this.width,
    this.height,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: item.fotoPath != null
          ? Foto(path: item.fotoPath!, width: width, height: height)
          : Container(
              width: width,
              height: height,
              color: c.primary.withAlpha(28),
              alignment: Alignment.center,
              child: Icon(
                iconoCategoria(item.categoria),
                size: (height ?? 64) * 0.45,
                color: c.primary,
              ),
            ),
    );
  }
}
