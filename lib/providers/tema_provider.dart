import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/services/preferencias_service.dart';

final temaProvider = AsyncNotifierProvider<Tema, ThemeMode>(Tema.new);

class Tema extends AsyncNotifier<ThemeMode> {
  @override
  Future<ThemeMode> build() async {
    try {
      return await PreferenciasService.cargarTema();
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<bool> cambiar(ThemeMode modo) async {
    final ok = await PreferenciasService.guardarTema(modo);
    if (ok && ref.mounted) state = AsyncData(modo);
    return ok;
  }
}
