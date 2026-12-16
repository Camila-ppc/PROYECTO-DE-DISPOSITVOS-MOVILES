import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';

/// Único punto de entrada a ML Kit en MainActivity.kt.
class OcrService {
  static const MethodChannel _canal = MethodChannel('ucb_perdidos/ocr');

  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // El controlador traduce los errores de plataforma según la pantalla.
  static Future<String> leer(String ruta) async {
    final texto = await _canal.invokeMethod<String>('reconocerTexto', ruta);
    return texto?.trim() ?? '';
  }
}
