import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ucb_perdidos/models/alerta.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/services/nube_service.dart';

class DatosGuardados {
  final List<Item> items;
  final List<Alerta> alertas;
  final bool recuperado;
  // Los indicadores de la sesión no forman parte del JSON guardado.
  final bool errorGuardado;

  DatosGuardados(
    List<Item> items,
    List<Alerta> alertas, {
    this.recuperado = false,
    this.errorGuardado = false,
  })  : items = List.unmodifiable(items),
        alertas = List.unmodifiable(alertas);

  DatosGuardados._(
    this.items,
    this.alertas,
    this.recuperado,
    this.errorGuardado,
  );

  DatosGuardados copyWith({
    List<Item>? items,
    List<Alerta>? alertas,
    bool? recuperado,
    bool? errorGuardado,
  }) =>
      DatosGuardados._(
        items == null ? this.items : List.unmodifiable(items),
        alertas == null ? this.alertas : List.unmodifiable(alertas),
        recuperado ?? this.recuperado,
        errorGuardado ?? this.errorGuardado,
      );

  Item? buscar(String id) => items.where((item) => item.id == id).firstOrNull;
}

/// Guarda las publicaciones en el teléfono para que no se pierdan al cerrar
/// la app. (Para compartirlas entre usuarios hace falta un backend.)
class StorageService {
  static const String _clave = 'ucb_perdidos_datos_v1';

  static const _respaldo = 'ucb_perdidos_datos_respaldo_v1';

  static DatosGuardados _decodificar(String texto) {
    final json = jsonDecode(texto) as Map<String, dynamic>;
    return DatosGuardados(
      [
        for (final i in json['items'] as List)
          Item.fromJson(i as Map<String, dynamic>),
      ],
      [
        for (final a in json['alertas'] as List)
          Alerta.fromJson(a as Map<String, dynamic>),
      ],
    );
  }

  static Future<DatosGuardados> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final principal = prefs.getString(_clave);
    final respaldo = prefs.getString(_respaldo);
    if (principal == null && respaldo == null) {
      return DatosGuardados([], []);
    }
    for (final texto in [principal, respaldo]) {
      if (texto == null) continue;
      try {
        final datos = _decodificar(texto);
        if (texto != principal) {
          return DatosGuardados(datos.items, datos.alertas, recuperado: true);
        }
        return datos;
      } catch (_) {
        // Intentar la copia anterior sin borrar los datos originales.
      }
    }
    throw const FormatException('No se pudieron recuperar los reportes.');
  }

  static Future<bool> guardar(List<Item> items, List<Alerta> alertas) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      // No sobrescribir datos si ninguna copia es legible.
      await cargar();
      final anterior = prefs.getString(_clave);
      final texto = jsonEncode({
        'items': [for (final i in items) i.toJson()],
        'alertas': [for (final a in alertas) a.toJson()],
      });
      if (anterior != null) {
        var valido = false;
        try {
          _decodificar(anterior);
          valido = true;
        } catch (_) {}
        if (valido && !await prefs.setString(_respaldo, anterior)) return false;
      }
      final ok = await prefs.setString(_clave, texto);
      if (ok && prefs.getString(_respaldo) == null) {
        try {
          await prefs.setString(_respaldo, texto);
        } catch (_) {}
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  /// Copia la foto a la carpeta de la app para que siga existiendo después.
  static Future<String?> guardarFoto(XFile? foto) async {
    if (foto == null) return null;
    // Con la nube activa la foto se sube para que el otro celular la vea.
    if (NubeService.disponible) {
      try {
        final url = await NubeService.subirFoto(
          await foto.readAsBytes(),
          mime: foto.mimeType,
        );
        if (url != null) return url;
      } catch (_) {
        // Si falla, se guarda solo en este teléfono como antes.
      }
    }
    if (kIsWeb) {
      final bytes = await foto.readAsBytes();
      // Limitar el tamaño para no agotar la cuota del navegador.
      if (bytes.length > 1024 * 1024) {
        throw const FormatException('Foto demasiado grande');
      }
      return 'data:image;base64,${base64Encode(bytes)}';
    }
    final base = await getApplicationDocumentsDirectory();
    final carpeta = Directory('${base.path}/fotos');
    await carpeta.create(recursive: true);
    final destino =
        '${carpeta.path}/${DateTime.now().microsecondsSinceEpoch}.jpg';
    await File(foto.path).copy(destino);
    return destino;
  }
}
