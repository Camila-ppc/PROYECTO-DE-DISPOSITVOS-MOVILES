import 'package:flutter/material.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';

class Tarjeta extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets margin;
  final EdgeInsets padding;

  const Tarjeta({
    super.key,
    required this.child,
    this.onTap,
    this.margin = const EdgeInsets.only(bottom: 10),
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: colorTarjeta(context),
      elevation: tema.brightness == Brightness.dark ? 0 : 1,
      shadowColor: ucbAzul.withAlpha(36),
      surfaceTintColor: Colors.transparent,
      margin: margin,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tema.colorScheme.outlineVariant.withAlpha(155)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
