import 'package:flutter/material.dart';

/// Aparece con fade + subida suave. Con [indice] se escalonan las listas.
class Entrada extends StatelessWidget {
  final Widget child;
  final int indice;
  const Entrada({super.key, required this.child, this.indice = 0});

  @override
  Widget build(BuildContext context) {
    final ms = 350 + (indice > 8 ? 8 : indice) * 80;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: ms),
      curve: Curves.easeOutCubic,
      builder: (_, v, hijo) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: hijo),
      ),
      child: child,
    );
  }
}

/// Número que "cuenta" hasta su valor.
class ContadorAnimado extends StatelessWidget {
  final int valor;
  final TextStyle? style;
  const ContadorAnimado({super.key, required this.valor, this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: valor.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text('${v.round()}', style: style),
    );
  }
}

/// Transición de pantalla: fade + leve deslizamiento.
Route<T> rutaSuave<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, anim, __, child) {
        final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curva,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
                .animate(curva),
            child: child,
          ),
        );
      },
    );
