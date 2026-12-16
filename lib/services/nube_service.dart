import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/item.dart';

/// Base de datos compartida (Supabase) para que varios celulares vean los
/// mismos reportes. Usa solo la API REST, sin paquetes extra.
///
/// Se activa SOLO si se pasan las claves al correr la app:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
/// Sin claves, la app funciona igual que antes (guardado local).
class NubeService {
  static const String _urlEntorno = String.fromEnvironment('SUPABASE_URL');
  static const String _claveEntorno = String.fromEnvironment('SUPABASE_KEY');

  /// Se puede reemplazar en los tests por un cliente falso.
  static http.Client cliente = http.Client();
  static String? urlParaPruebas;
  static String? claveParaPruebas;

  static String get _url {
    final u = (urlParaPruebas ?? _urlEntorno).trim();
    return u.endsWith('/') ? u.substring(0, u.length - 1) : u;
  }

  static String get _clave => (claveParaPruebas ?? _claveEntorno).trim();

  /// true si hay URL y clave configuradas.
  static bool get disponible => _url.isNotEmpty && _clave.isNotEmpty;

  static const Duration _espera = Duration(seconds: 12);

  static Map<String, String> get _cabeceras => {
        'apikey': _clave,
        // Las claves nuevas (sb_publishable_...) no son JWT: solo van en apikey.
        if (_clave.startsWith('eyJ')) 'Authorization': 'Bearer $_clave',
      };

  /// Descarga todos los reportes. Devuelve null si falla (sin internet, etc.).
  static Future<List<Item>?> traer() async {
    if (!disponible) return null;
    try {
      final res = await cliente
          .get(
            Uri.parse(
                '$_url/rest/v1/items?select=data&order=updated_at.desc&limit=500'),
            headers: _cabeceras,
          )
          .timeout(_espera);
      if (res.statusCode != 200) return null;
      final filas = jsonDecode(res.body) as List;
      final items = <Item>[];
      for (final fila in filas) {
        try {
          items.add(
              Item.fromJson((fila as Map)['data'] as Map<String, dynamic>));
        } catch (_) {
          // Un reporte dañado no debe tumbar a los demás.
        }
      }
      return items;
    } catch (_) {
      return null;
    }
  }

  /// Crea o actualiza reportes (upsert por id).
  static Future<bool> subir(List<Item> items) async {
    if (!disponible || items.isEmpty) return false;
    try {
      final ahora = DateTime.now().toUtc().toIso8601String();
      final res = await cliente
          .post(
            Uri.parse('$_url/rest/v1/items?on_conflict=id'),
            headers: {
              ..._cabeceras,
              'Content-Type': 'application/json',
              'Prefer': 'resolution=merge-duplicates,return=minimal',
            },
            body: jsonEncode([
              for (final i in items)
                {'id': i.id, 'data': i.toJson(), 'updated_at': ahora},
            ]),
          )
          .timeout(_espera);
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Sube una foto al bucket público "fotos" y devuelve su enlace.
  static Future<String?> subirFoto(Uint8List bytes, {String? mime}) async {
    if (!disponible) return null;
    try {
      final tipo = (mime == null || mime.isEmpty) ? 'image/jpeg' : mime;
      final ext = tipo.contains('png') ? 'png' : 'jpg';
      final nombre =
          '${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 20)}.$ext';
      final res = await cliente
          .post(
            Uri.parse('$_url/storage/v1/object/fotos/$nombre'),
            headers: {
              ..._cabeceras,
              'Content-Type': tipo,
              'x-upsert': 'true',
            },
            body: bytes,
          )
          .timeout(const Duration(seconds: 30));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      return '$_url/storage/v1/object/public/fotos/$nombre';
    } catch (_) {
      return null;
    }
  }

  static const String _claveId = 'ucb_dispositivo_id';

  /// Identificador anónimo de este celular (sirve para saber quién publicó).
  static Future<String> miId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_claveId);
    if (id == null || id.isEmpty) {
      id =
          'd${DateTime.now().microsecondsSinceEpoch}${Random().nextInt(1 << 30)}';
      await prefs.setString(_claveId, id);
    }
    return id;
  }

  /// Autor para un reporte nuevo: vacío si no hay nube.
  static Future<String> idAutor() async {
    if (!disponible) return '';
    return miId();
  }
}
