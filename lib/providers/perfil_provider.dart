import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/preferencias_service.dart';

typedef Perfil = ({String nombre, String contacto});

/// Nombre y contacto del usuario de este celular.
final perfilProvider = AsyncNotifierProvider<ControlPerfil, Perfil>(
  ControlPerfil.new,
);

class ControlPerfil extends AsyncNotifier<Perfil> {
  @override
  Future<Perfil> build() => PreferenciasService.cargarPerfil();

  Future<bool> guardar(String nombre, String contacto) async {
    final ok = await PreferenciasService.guardarPerfil(nombre, contacto);
    if (ok && ref.mounted) {
      state = AsyncData((nombre: nombre, contacto: contacto));
    }
    return ok;
  }
}
