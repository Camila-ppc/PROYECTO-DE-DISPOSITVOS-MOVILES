import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';

enum FlujoOcr { publicacion, independiente }

class EstadoOcr {
  const EstadoOcr({
    this.foto,
    this.texto = '',
    this.eligiendo = false,
    this.leyendo = false,
    this.mensaje,
  });
  final XFile? foto;
  final String texto;
  final bool eligiendo;
  final bool leyendo;
  final String? mensaje;
  bool get ocupado => eligiendo || leyendo;
}

final ocrProvider =
    NotifierProvider.autoDispose.family<Ocr, EstadoOcr, FlujoOcr>(Ocr.new);

class Ocr extends Notifier<EstadoOcr> {
  Ocr(this.flujo);
  final FlujoOcr flujo;
  bool get _publicacion => flujo == FlujoOcr.publicacion;
  Future<String>? _lectura;

  @override
  EstadoOcr build() => const EstadoOcr();

  Future<bool> seleccionar(ImageSource origen) async {
    if (state.eligiendo || (!_publicacion && state.leyendo)) return false;
    state = EstadoOcr(
      foto: state.foto,
      texto: state.texto,
      leyendo: state.leyendo,
      eligiendo: true,
    );
    String? error;
    try {
      final foto = await ref.read(elegirFotoProvider)(
        origen,
        publicacion: _publicacion,
      );
      if (!ref.mounted || foto == null) return false;
      _lectura = null;
      state = EstadoOcr(foto: foto);
      if (_publicacion && ref.read(ocrDisponibleProvider)) {
        unawaited(reconocer());
      }
      return true;
    } on MissingPluginException {
      error = _publicacion
          ? 'Esta opción de foto no está disponible. Podés seguir con el reporte.'
          : 'El selector de fotos no está disponible en este dispositivo.';
    } catch (e) {
      if (e is PlatformException && e.code.startsWith('camera_access')) {
        error = _publicacion
            ? 'Habilitá la cámara en Ajustes o elegí una foto de la galería.'
            : 'No hay acceso a la cámara. Elegí una foto de la galería o habilitá la cámara en Ajustes.';
      } else {
        error = _publicacion
            ? 'No se pudo abrir la foto. Probá de nuevo o seguí con el reporte.'
            : 'No se pudo abrir la foto. Volvé a intentar o elegí otra.';
      }
    } finally {
      if (ref.mounted && state.eligiendo) {
        state = EstadoOcr(
          foto: state.foto,
          texto: state.texto,
          leyendo: state.leyendo,
          mensaje: error,
        );
      }
    }
    return false;
  }

  void quitar() {
    _lectura = null;
    state = const EstadoOcr();
  }

  // La IA y el guardado esperan la misma lectura que inició la selección.
  Future<String> get resultado => _lectura ?? Future.value(state.texto);

  Future<String> reconocer() {
    final foto = state.foto;
    if (foto == null || state.ocupado) return resultado;
    state = EstadoOcr(foto: foto, texto: state.texto, leyendo: true);
    return _lectura = _leer(foto);
  }

  Future<String> _leer(XFile foto) async {
    var texto = '';
    String? mensaje;
    try {
      final lectura = ref.read(leerTextoProvider)(foto.path);
      texto = (await (_publicacion
              ? lectura.timeout(const Duration(seconds: 10))
              : lectura))
          .trim();
      if (texto.isEmpty && !_publicacion) {
        mensaje =
            'No se detectó texto. Tomá o elegí una foto con buena luz y con las letras de cerca.';
      }
    } on MissingPluginException {
      mensaje = 'La lectura de fotos está disponible en Android.';
    } catch (_) {
      mensaje =
          'No se pudo leer la imagen. Volvé a intentar o elegí otra foto.';
    }
    if (ref.mounted && identical(state.foto, foto)) {
      state = EstadoOcr(
        foto: foto,
        texto: texto,
        mensaje: mensaje,
        eligiendo: state.eligiendo,
      );
    }
    return texto;
  }
}
