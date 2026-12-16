import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/item.dart';
import '../services/storage_service.dart';
import 'servicios_provider.dart';

// Si ambas copias están dañadas solo el usuario inicia otra lectura.
final reportesProvider = AsyncNotifierProvider<Reportes, DatosGuardados>(
  Reportes.new,
  retry: (_, __) => null,
);

final itemsProvider = Provider(
  (ref) =>
      ref.watch(reportesProvider.select((datos) => datos.value?.items)) ??
      const <Item>[],
);

final porIdProvider = Provider(
  (ref) => Map<String, Item>.unmodifiable({
    for (final item in ref.watch(itemsProvider)) item.id: item,
  }),
);

final reporteProvider = Provider.autoDispose.family<Item?, String>(
  (ref, id) => ref.watch(porIdProvider.select((items) => items[id])),
);

final resumenProvider = Provider((ref) {
  final items = ref.watch(itemsProvider);
  final activos = items.where((i) => !i.reclamado);
  return (
    perdidos: activos.where((i) => !i.encontrado).length,
    encontrados: activos.where((i) => i.encontrado).length,
    reclamados: items.where((i) => i.reclamado).length,
  );
});

class Reportes extends AsyncNotifier<DatosGuardados> {
  Future<void> _cola = Future.value();

  @override
  Future<DatosGuardados> build() => ref.watch(cargarDatosProvider)();

  // La transformación se calcula al llegar su turno, sobre la última versión.
  // Una publicación o un reclamo solo se confirman si se escribieron en disco.
  Future<bool> actualizar(
    DatosGuardados? Function(DatosGuardados) transformar, {
    bool conservarSiFalla = false,
  }) {
    final operacion = _cola.then((_) async {
      if (!ref.mounted) return false;
      final actual = state.isLoading ? await future : state.requireValue;
      if (!ref.mounted) return false;
      final siguiente = transformar(actual);
      if (siguiente == null) return false;
      if (identical(siguiente, actual)) return true;

      var ok = false;
      try {
        ok = await ref.read(guardarDatosProvider)(
          siguiente.items,
          siguiente.alertas,
        );
      } catch (_) {
        // El mismo tratamiento que un false de SharedPreferences.
      }
      if (!ref.mounted) return false;
      if (ok) {
        state = AsyncData(
          siguiente.copyWith(recuperado: false, errorGuardado: false),
        );
      } else if (conservarSiFalla) {
        state = AsyncData(siguiente.copyWith(errorGuardado: true));
      }
      return ok;
    }).catchError((Object _) => false);
    _cola = operacion.then<void>((_) {});
    return operacion;
  }

  Future<bool> crear(Item nuevo) => actualizar(
        (datos) => datos.buscar(nuevo.id) != null
            ? null
            : datos.copyWith(items: [nuevo, ...datos.items]),
      );

  Future<bool> reintentar() =>
      actualizar((datos) => datos.copyWith(), conservarSiFalla: true);

  Future<bool> reclamar(Item original, {String por = ''}) =>
      actualizar((datos) {
        final actual = datos.buscar(original.id);
        if (actual == null ||
            !actual.encontrado ||
            actual.reclamado ||
            actual.pregunta != original.pregunta ||
            actual.respuesta != original.respuesta) {
          return null;
        }
        return datos.copyWith(
          items: [
            for (final item in datos.items)
              item.id == original.id
                  ? item.copyWith(reclamado: true, reclamadoPor: por)
                  : item,
          ],
        );
      });
}

enum ResultadoReclamo { verificado, incorrecto, bloqueado, fallo }

/// Intentos fallidos por reporte, para que no se adivine la respuesta.
const maxIntentos = 3;
final intentosProvider = NotifierProvider<Intentos, Map<String, int>>(
  Intentos.new,
);

class Intentos extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void fallar(String id) => state = {...state, id: (state[id] ?? 0) + 1};
}

final reclamoProvider =
    NotifierProvider.autoDispose.family<Reclamo, bool, String>(Reclamo.new);

class Reclamo extends Notifier<bool> {
  Reclamo(this.id);
  final String id;
  @override
  bool build() => false;

  Future<ResultadoReclamo> verificar(
    String respuesta, {
    String por = '',
  }) async {
    final item = ref.read(porIdProvider)[id];
    if (state || item == null || !item.encontrado || item.reclamado) {
      return ResultadoReclamo.fallo;
    }
    if ((ref.read(intentosProvider)[id] ?? 0) >= maxIntentos) {
      return ResultadoReclamo.bloqueado;
    }
    state = true;
    try {
      if ((item.pregunta ?? '').isNotEmpty &&
          !await ref.read(verificarRespuestaProvider)(
            pregunta: item.pregunta!,
            esperada: item.respuesta ?? '',
            dada: respuesta,
          )) {
        if (!ref.mounted) return ResultadoReclamo.fallo;
        ref.read(intentosProvider.notifier).fallar(id);
        return ResultadoReclamo.incorrecto;
      }
      if (!ref.mounted) return ResultadoReclamo.fallo;
      final ok =
          await ref.read(reportesProvider.notifier).reclamar(item, por: por);
      return ok ? ResultadoReclamo.verificado : ResultadoReclamo.fallo;
    } catch (_) {
      return ResultadoReclamo.fallo;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
