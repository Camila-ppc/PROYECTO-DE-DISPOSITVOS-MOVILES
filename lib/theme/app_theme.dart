import 'package:flutter/material.dart';

// Colores UCB
const ucbAzul = Color(0xFF0B3A8F);
const ucbAzulOscuro = Color(0xFF07265F);
const ucbDorado = Color(0xFFFFC20E);
const textoSobreDorado = Color(0xFF2B2000);
const anchoContenido = 720.0;

/// Modo claro / oscuro (se cambia desde el Perfil). Por defecto sigue al teléfono.
final ValueNotifier<ThemeMode> temaNotifier = ValueNotifier(ThemeMode.system);

Color colorTarjeta(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF172036)
        : Colors.white;

class AppTheme {
  static ThemeData claro() => _build(Brightness.light);
  static ThemeData oscuro() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: ucbAzul, brightness: b);
    final scheme = base.copyWith(
      primary: dark ? const Color(0xFF9CC0FF) : ucbAzul,
      onPrimary: dark ? const Color(0xFF05204F) : Colors.white,
      secondary: ucbDorado,
      onSecondary: textoSobreDorado,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0C1220) : const Color(0xFFF4F7FC),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: scheme.onSurface,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF172036) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: ucbDorado,
        backgroundColor: dark ? const Color(0xFF111A2E) : Colors.white,
        iconTheme: WidgetStateProperty.resolveWith(
          (estados) => IconThemeData(
            color: estados.contains(WidgetState.selected)
                ? textoSobreDorado
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: ucbDorado,
        foregroundColor: textoSobreDorado,
        extendedTextStyle: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
