import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ucb_perdidos/services/ia_service.dart';
import 'package:ucb_perdidos/services/match_service.dart';
import 'package:ucb_perdidos/services/nube_service.dart';
import 'package:ucb_perdidos/services/ocr_service.dart';
import 'package:ucb_perdidos/services/storage_service.dart';
import 'package:ucb_perdidos/services/verificacion_service.dart';

// Las funciones se pueden sustituir individualmente en ProviderContainer.
final cargarDatosProvider = Provider((ref) => StorageService.cargar);
final guardarDatosProvider = Provider((ref) => StorageService.guardar);
final guardarFotoProvider = Provider((ref) => StorageService.guardarFoto);
final buscarParesProvider = Provider((ref) => MatchService.buscar);
final verificarRespuestaProvider = Provider(
  (ref) => VerificacionService.respuestaCorrecta,
);

final nubeActivaProvider = Provider((ref) => NubeService.disponible);
final traerProvider = Provider((ref) => NubeService.traer);
final subirProvider = Provider((ref) => NubeService.subir);
final autorProvider = FutureProvider<String>((ref) async {
  if (!ref.watch(nubeActivaProvider)) return '';
  return NubeService.miId();
}, retry: (_, __) => null);

final iaActivaProvider = Provider((ref) => IaService.disponible);
final nombreIaProvider = Provider((ref) => IaService.nombre);
final describirFotoProvider = Provider((ref) => IaService.describirFoto);
final ocrDisponibleProvider = Provider((ref) => OcrService.disponible);
final leerTextoProvider = Provider((ref) => OcrService.leer);
final elegirFotoProvider = Provider((ref) {
  final selector = ImagePicker();
  return (ImageSource fuente, {required bool publicacion}) =>
      selector.pickImage(
        source: fuente,
        imageQuality: publicacion ? 70 : null,
        maxWidth: publicacion ? 1280 : 2560,
        maxHeight: publicacion ? 1280 : 2560,
      );
});
