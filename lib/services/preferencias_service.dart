import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferenciasService {
  static const _clave = 'ucb_tema';
  static Future<ThemeMode> cargarTema() async {
    final prefs = await SharedPreferences.getInstance();
    final nombre = prefs.getString(_clave);
    return ThemeMode.values
        .firstWhere((m) => m.name == nombre, orElse: () => ThemeMode.system);
  }

  static const _claveOnboarding = 'ucb_onboarding_visto';
  static Future<bool> onboardingVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_claveOnboarding) ?? false;
    } catch (_) {
      return true;
    } // si falla, no bloqueamos la app
  }

  static Future<void> marcarOnboardingVisto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_claveOnboarding, true);
    } catch (_) {}
  }

  static Future<bool> guardarTema(ThemeMode modo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_clave, modo.name);
    } catch (_) {
      return false;
    }
  }
}
