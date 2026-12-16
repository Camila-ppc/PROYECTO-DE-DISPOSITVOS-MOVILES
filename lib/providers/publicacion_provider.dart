import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/categorias.dart';
import '../models/item.dart';
import 'ocr_provider.dart';
import 'perfil_provider.dart';
import 'reportes_provider.dart';
import 'servicios_provider.dart';

enum ErrorCampo { tipo, titulo, pregunta, respuesta }

class Borrador {
  const Borrador({
    required this.id,
    this.paso = 0,
    this.encontrado,
    this.categoria,
    this.titulo = '',
    this.descripcion = '',
    this.lugar = '',
    this.pregunta = '',
    this.respuesta = '',
    this.mostrarError = false,
    this.iaIntentada = false,
    this.cargandoIa = false,
    this.estadoIa,
    this.guardando = false,
    this.errorGuardado,
    this.publicado = false,
  });

  final String id;
  final int paso;
  final bool? encontrado;
  final String? categoria;
  final String titulo, descripcion, lugar, pregunta, respuesta;
  final bool mostrarError, iaIntentada, cargandoIa, guardando, publicado;
  final String? estadoIa, errorGuardado;

  ErrorCampo? get error {
    if (encontrado == null) return ErrorCampo.tipo;
    if (paso >= 1 && titulo.trim().isEmpty) return ErrorCampo.titulo;
    if (paso == 2 && encontrado!) {
      final sinPregunta = pregunta.trim().isEmpty;
      final sinRespuesta = respuesta.trim().isEmpty;
      if (sinPregunta != sinRespuesta) {
        return sinPregunta ? ErrorCampo.pregunta : ErrorCampo.respuesta;
      }
    }
    return null;
  }

  Borrador copyWith({
    int? paso,
    bool? encontrado,
    String? categoria,
    String? titulo,
    String? descripcion,
    String? lugar,
    String? pregunta,
    String? respuesta,
    bool? mostrarError,
    bool? iaIntentada,
    bool? cargandoIa,
    String? estadoIa,
    bool? guardando,
    String? errorGuardado,
    bool? publicado,
    bool limpiarIa = false,
    bool limpiarError = false,
  }) =>
      Borrador(
        id: id,
        paso: paso ?? this.paso,
        encontrado: encontrado ?? this.encontrado,
        categoria: categoria ?? this.categoria,
        titulo: titulo ?? this.titulo,
        descripcion: descripcion ?? this.descripcion,
        lugar: lugar ?? this.lugar,
        pregunta: pregunta ?? this.pregunta,
        respuesta: respuesta ?? this.respuesta,
        mostrarError: mostrarError ?? this.mostrarError,
        iaIntentada: iaIntentada ?? this.iaIntentada,
        cargandoIa: cargandoIa ?? this.cargandoIa,
        estadoIa: limpiarIa ? null : estadoIa ?? this.estadoIa,
        guardando: guardando ?? this.guardando,
        publicado: publicado ?? this.publicado,
        errorGuardado:
            limpiarError ? null : errorGuardado ?? this.errorGuardado,
      );
}

final publicacionProvider = NotifierProvider.autoDispose<Publicacion, Borrador>(
  Publicacion.new,
);
final fotoPublicacionProvider = ocrProvider(FlujoOcr.publicacion);

class Publicacion extends Notifier<Borrador> {
  String? _rutaGuardada;

  @override
  Borrador build() {
    ref.watch(fotoPublicacionProvider.notifier);
    return Borrador(id: DateTime.now().microsecondsSinceEpoch.toString());
  }

  void editar({
    bool? encontrado,
    String? categoria,
    String? titulo,
    String? descripcion,
    String? lugar,
    String? pregunta,
    String? respuesta,
  }) {
    if (state.guardando || state.publicado) return;
    state = state.copyWith(
      encontrado: encontrado,
      categoria: categoria,
      titulo: titulo,
      descripcion: descripcion,
      lugar: lugar,
      pregunta: pregunta,
      respuesta: respuesta,
      mostrarError: encontrado != null || titulo != null ? false : null,
    );
  }

  void _reiniciarFoto() {
    _rutaGuardada = null;
    state = state.copyWith(
      iaIntentada: false,
      cargandoIa: false,
      limpiarIa: true,
    );
  }

  Future<void> tomarFoto(ImageSource fuente) async {
    if (state.guardando) return;
    final cambio =
        await ref.read(fotoPublicacionProvider.notifier).seleccionar(fuente);
    if (ref.mounted && cambio) _reiniciarFoto();
  }

  void quitarFoto() {
    if (state.guardando) return;
    ref.read(fotoPublicacionProvider.notifier).quitar();
    _reiniciarFoto();
  }

  Future<void> autocompletar() async {
    final foto = ref.read(fotoPublicacionProvider).foto;
    if (foto == null ||
        !ref.read(iaActivaProvider) ||
        state.cargandoIa ||
        state.guardando) {
      return;
    }
    final nombre = ref.read(nombreIaProvider);
    bool vigente() =>
        ref.mounted &&
        identical(ref.read(fotoPublicacionProvider).foto, foto) &&
        !state.guardando &&
        !state.publicado;
    state = state.copyWith(
      iaIntentada: true,
      cargandoIa: true,
      limpiarIa: true,
    );
    try {
      final texto = await ref.read(fotoPublicacionProvider.notifier).resultado;
      if (!vigente()) return;
      final datos = await ref.read(describirFotoProvider)(
        foto,
        textoOcr: texto,
      );
      if (!vigente()) return;
      state = state.copyWith(
        titulo: state.titulo.trim().isEmpty ? datos['titulo'] : null,
        descripcion:
            state.descripcion.trim().isEmpty ? datos['descripcion'] : null,
        categoria: state.categoria ?? categoriaValida(datos['categoria']),
        cargandoIa: false,
        mostrarError: false,
        estadoIa:
            'Revisá los datos. $nombre solo sugirió valores en los campos vacíos.',
      );
    } catch (_) {
      if (vigente()) {
        state = state.copyWith(
          cargandoIa: false,
          estadoIa:
              '$nombre no pudo analizar la foto. Completá los datos a mano o volvé a intentar.',
        );
      }
    }
  }

  void atras() {
    if (!state.guardando && state.paso > 0) _ir(state.paso - 1);
  }

  void _ir(int paso) {
    state = state.copyWith(paso: paso, mostrarError: false, limpiarError: true);
    if (paso == 1 && !state.iaIntentada && state.titulo.trim().isEmpty) {
      unawaited(autocompletar());
    }
  }

  /// Devuelve el identificador únicamente al completar la escritura local.
  Future<String?> siguiente() async {
    if (state.guardando ||
        state.publicado ||
        ref.read(fotoPublicacionProvider).eligiendo) {
      return null;
    }
    if (state.error != null) {
      state = state.copyWith(mostrarError: true);
      return null;
    }
    if (state.paso < 2) {
      _ir(state.paso + 1);
      return null;
    }
    state = state.copyWith(
      guardando: true,
      cargandoIa: false,
      limpiarError: true,
    );
    final borrador = state;
    try {
      _rutaGuardada ??= await ref.read(guardarFotoProvider)(
        ref.read(fotoPublicacionProvider).foto,
      );
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          guardando: false,
          errorGuardado:
              'No se pudo guardar la foto. Reintentá o volvé al paso 1 para cambiarla o quitarla.',
        );
      }
      return null;
    }
    if (!ref.mounted) return null;
    try {
      final texto = await ref.read(fotoPublicacionProvider.notifier).resultado;
      if (!ref.mounted) return null;
      final autor = await ref.read(autorProvider.future);
      if (!ref.mounted) return null;
      final perfil = await ref.read(perfilProvider.future);
      if (!ref.mounted) return null;
      final item = Item(
        autorNombre: perfil.nombre,
        autorContacto: perfil.contacto,
        autorId: autor,
        id: borrador.id,
        titulo: borrador.titulo.trim(),
        descripcion: borrador.descripcion.trim(),
        lugar: borrador.lugar.trim(),
        encontrado: borrador.encontrado!,
        fotoPath: _rutaGuardada,
        textoOcr: texto,
        categoria: borrador.categoria ?? 'Otros',
        pregunta: borrador.encontrado! ? borrador.pregunta.trim() : null,
        respuesta: borrador.encontrado! ? borrador.respuesta.trim() : null,
      );
      final ok = await ref.read(reportesProvider.notifier).crear(item);
      if (!ref.mounted) return null;
      if (ok) {
        state = state.copyWith(publicado: true, guardando: false);
        return item.id;
      }
    } catch (_) {
      if (ref.mounted && ref.read(autorProvider).hasError) {
        ref.invalidate(autorProvider);
      }
    }
    if (ref.mounted) {
      state = state.copyWith(
        guardando: false,
        errorGuardado:
            'No se pudo guardar el reporte. Tus datos siguen aquí. Volvé a intentar.',
      );
    }
    return null;
  }
}
