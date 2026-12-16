import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/item.dart';
import '../services/storage_service.dart';
import 'alertas_provider.dart';
import 'reportes_provider.dart';
import 'servicios_provider.dart';

enum EstadoNube { local, conectando, sincronizado, errorDescarga, pendiente }

final sincronizacionProvider =
    NotifierProvider.autoDispose<Sincronizacion, EstadoNube>(
  Sincronizacion.new,
);

class Sincronizacion extends Notifier<EstadoNube> {
  final _subido = <String, String>{};
  Future<void>? _enCurso;

  @override
  EstadoNube build() {
    if (!ref.watch(nubeActivaProvider)) return EstadoNube.local;
    final timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => sincronizar(),
    );
    ref.onDispose(timer.cancel);
    // Tanto la primera carga como las escrituras locales despiertan la nube.
    ref.listen(reportesProvider, (anterior, actual) {
      // Al guardar lo recién descargado también cambian los reportes.
      // El ciclo activo ya va a revisar las subidas pendientes.
      if (_enCurso == null &&
          actual.hasValue &&
          !actual.isLoading &&
          actual.value?.errorGuardado == false &&
          (anterior?.value?.items != actual.value?.items ||
              anterior?.value?.errorGuardado == true)) {
        scheduleMicrotask(() {
          if (ref.mounted) sincronizar();
        });
      }
    }, fireImmediately: true);
    return EstadoNube.conectando;
  }

  // Si se publica durante una descarga se espera esa misma petición.
  Future<void> sincronizar() =>
      _enCurso ??= _ejecutar().whenComplete(() => _enCurso = null);

  Future<void> _ejecutar() async {
    if (!ref.mounted || !ref.read(nubeActivaProvider)) return;
    final estado = ref.read(reportesProvider);
    if (!estado.hasValue || estado.isLoading || estado.hasError) return;
    try {
      final autor = await ref.read(autorProvider.future);
      if (!ref.mounted) return;
      final remotos = await ref.read(traerProvider)();
      if (!ref.mounted) return;
      if (remotos == null) {
        state = EstadoNube.errorDescarga;
        return;
      }
      final firmas = {for (final r in remotos) r.id: jsonEncode(r.toJson())};
      final ok = await ref.read(reportesProvider.notifier).actualizar((datos) {
        if (!ref.mounted) return null;
        return _mezclar(datos, remotos, firmas, autor);
      }, conservarSiFalla: true);
      if (!ref.mounted) return;
      final datos = ref.read(reportesProvider).value;
      if (!ok || datos == null || datos.errorGuardado) {
        state = EstadoNube.pendiente;
        return;
      }
      _subido.addAll(firmas);
      final pendientes = <Item>[];
      final versiones = <String, String>{};
      for (final item in datos.items) {
        final firma = jsonEncode(item.toJson());
        if (_subido[item.id] != firma) {
          pendientes.add(item);
          versiones[item.id] = firma;
        }
      }
      if (pendientes.isNotEmpty) {
        final subidos = await ref.read(subirProvider)(pendientes);
        if (!ref.mounted) return;
        if (!subidos) {
          state = EstadoNube.pendiente;
          return;
        }
        _subido.addAll(versiones);
      }
      state = EstadoNube.sincronizado;
    } catch (_) {
      // Las firmas pendientes se vuelven a comprobar en el siguiente ciclo.
      if (!ref.mounted) return;
      state = EstadoNube.errorDescarga;
      if (ref.read(autorProvider).hasError) {
        ref.invalidate(autorProvider);
      }
    }
  }

  DatosGuardados _mezclar(
    DatosGuardados datos,
    List<Item> remotos,
    Map<String, String> firmas,
    String autor,
  ) {
    final items = {for (final i in datos.items) i.id: i};
    final propios = <Item>[];
    var cambio = false;
    for (final remoto in remotos) {
      final id = remoto.id;
      final local = items[id];
      if (local == null) {
        items[id] = remoto;
        cambio = true;
        continue;
      }
      final firmaLocal = jsonEncode(local.toJson());
      if (firmaLocal == firmas[id]) continue;
      if (_subido[id] == firmaLocal) {
        items[id] = remoto;
      } else {
        // En conflicto se conserva el reclamo y la unión de coincidencias.
        final conocidas = local.coincidencias.map((c) => c.itemId).toSet();
        final adicionales =
            remoto.coincidencias.where((c) => conocidas.add(c.itemId)).toList();
        if (adicionales.isEmpty && (local.reclamado || !remoto.reclamado)) {
          continue;
        }
        items[id] = local.copyWith(
          reclamado: local.reclamado || remoto.reclamado,
          reclamadoPor: local.reclamadoPor.isNotEmpty
              ? local.reclamadoPor
              : remoto.reclamadoPor,
          coincidencias: [...local.coincidencias, ...adicionales],
        );
      }
      if (autor.isNotEmpty && local.autorId == autor) propios.add(local);
      cambio = true;
    }
    if (!cambio) return datos;
    var avisos = datos.alertas;
    for (final previo in propios) {
      final nuevo = items[previo.id]!;
      final conocidas = previo.coincidencias.map((c) => c.itemId).toSet();
      avisos = agregarAvisos(
        avisos,
        nuevo,
        nuevo.coincidencias.where((c) => !conocidas.contains(c.itemId)),
        items,
      );
    }
    return datos.copyWith(
      items: items.values.toList()..sort((a, b) => b.fecha.compareTo(a.fecha)),
      alertas: avisos,
    );
  }
}
