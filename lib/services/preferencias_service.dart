import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferenciasService {
  static const _clave = 'ucb_tema';
  static Future<ThemeMode> cargarTema() async {
    final prefs = await SharedPreferences.getInstance();
    final nombre = prefs.getString(_clave);
    return ThemeMode.values.firstWhere((m) => m.name == nombre,
        orElse: () => ThemeMode.system);
  }
  static Future<bool> guardarTema(ThemeMode modo) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_clave, modo.name);
    } catch (_) { return false; }
  }
}
