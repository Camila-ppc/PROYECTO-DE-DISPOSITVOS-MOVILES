import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';

/// Lupa dibujada: lente transparente, aro oscuro y mango dorado.
class LupaPintada extends StatelessWidget {
  final double tamano;
  const LupaPintada({super.key, this.tamano = 120});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(tamano), painter: _LupaPainter());
}

class _LupaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = s * 0.34;
    final centro = Offset(s * 0.40, s * 0.40);
    final dir = Offset(math.cos(math.pi / 4), math.sin(math.pi / 4));

    // Mango
    canvas.drawLine(
      centro + dir * r,
      centro + dir * (r + s * 0.34),
      Paint()
        ..color = ucbDorado
        ..strokeWidth = s * 0.11
        ..strokeCap = StrokeCap.round,
    );
    // Lente
    canvas.drawCircle(centro, r, Paint()..color = Colors.white.withAlpha(55));
    canvas.drawCircle(
      centro,
      r,
      Paint()
        ..color = const Color(0xFF0F1F3D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.07,
    );
    // Brillo
    canvas.drawArc(
      Rect.fromCircle(center: centro, radius: r * 0.68),
      math.pi * 1.1,
      math.pi * 0.5,
      false,
      Paint()
        ..color = Colors.white.withAlpha(150)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.03
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ilustración del onboarding: un "campus" circular con una lupa que se mueve.
/// [pagina]: 0 = mapa con pines, 1 = foto + IA, 2 = aviso de coincidencia.
class IlustracionOnboarding extends StatefulWidget {
  final int pagina;
  const IlustracionOnboarding({super.key, required this.pagina});

  @override
  State<IlustracionOnboarding> createState() => _IlustracionOnboardingState();
}

class _IlustracionOnboardingState extends State<IlustracionOnboarding>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bloque(double l, double t, double w, double h, {double giro = 0}) {
    return Positioned(
      left: l,
      top: t,
      child: Transform.rotate(
        angle: giro,
        child: Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(16),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  Widget _pin(double l, double t, double fase, double t01) {
    final escala = 1 + 0.14 * math.sin(2 * math.pi * (t01 * 2) + fase);
    return Positioned(
      left: l,
      top: t,
      child: Transform.scale(
        scale: escala,
        child: const Icon(Icons.location_on, color: ucbDorado, size: 38),
      ),
    );
  }

  List<Widget> _contenido(double t01) {
    switch (widget.pagina) {
      case 1:
        return [
          Positioned(
            left: 78,
            top: 62,
            child: Container(
              width: 104,
              height: 128,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(235),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.photo_camera_outlined,
                size: 46,
                color: ucbAzulOscuro,
              ),
            ),
          ),
          Positioned(
            left: 150,
            top: 46,
            child: Transform.scale(
              scale: 1 + 0.2 * math.sin(2 * math.pi * (t01 * 3)),
              child: const Icon(Icons.auto_awesome, color: ucbDorado, size: 40),
            ),
          ),
        ];
      case 2:
        return [
          Positioned(
            left: 88,
            top: 70,
            child: Transform.scale(
              scale: 1 + 0.1 * math.sin(2 * math.pi * (t01 * 3)),
              child: const Icon(
                Icons.notifications_active,
                color: ucbDorado,
                size: 84,
              ),
            ),
          ),
          Positioned(
            left: 140,
            top: 56,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.shade500,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '92%',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ];
      default:
        return [
          _pin(66, 62, 0, t01),
          _pin(166, 54, 1.6, t01),
          _pin(58, 150, 3.1, t01),
          _pin(158, 158, 4.4, t01),
          _pin(112, 104, 5.5, t01),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 260,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t01 = _c.value;
          final ang = 2 * math.pi * t01;
          final dx = 62 * math.sin(ang);
          final dy = 46 * math.sin(2 * ang);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              ClipOval(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF22324F), Color(0xFF0F1A30)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    children: [
                      _bloque(22, 36, 70, 44, giro: -0.1),
                      _bloque(150, 28, 84, 38, giro: 0.08),
                      _bloque(30, 170, 80, 50, giro: 0.1),
                      _bloque(150, 176, 72, 44, giro: -0.08),
                      _bloque(104, 118, 56, 40),
                    ],
                  ),
                ),
              ),
              ..._contenido(t01),
              Align(
                alignment: Alignment.center,
                child: Transform.translate(
                  offset: Offset(dx + 12, dy + 12),
                  child: Transform.rotate(
                    angle: 0.12 * math.sin(ang * 2),
                    child: const LupaPintada(tamano: 124),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
