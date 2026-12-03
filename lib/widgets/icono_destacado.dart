import 'package:flutter/material.dart';

class IconoDestacado extends StatelessWidget {
  final IconData icono;

  const IconoDestacado(this.icono, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Icon(icono, color: color, size: 22),
      ),
    );
  }
}
