import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/providers/alertas_provider.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/providers/sincronizacion_provider.dart';

class ParCoincidencia {
  final Item perdido;
  final Item encontrado;
  final Coincidencia coincidencia;
  const ParCoincidencia(this.perdido, this.encontrado, this.coincidencia);
}

final coincidenciasProvider = Provider<List<ParCoincidencia>>((ref) {
  final porId = ref.watch(porIdProvider);
  final pares = <ParCoincidencia>[];
  for (final p in porId.values.where((i) => !i.encontrado && !i.reclamado)) {
    final vistos = <String>{};
    for (final c in p.coincidencias) {
      final e = porId[c.itemId];
      if (e == null || !e.encontrado || e.reclamado || !vistos.add(e.id)) {
        continue;
      }
      pares.add(ParCoincidencia(p, e, c));
    }
  }
  pares.sort(
    (a, b) => b.coincidencia.puntaje.compareTo(a.coincidencia.puntaje),
  );
  return List.unmodifiable(pares);
});

final relacionadasProvider =
    Provider.autoDispose.family<List<Coincidencia>, String>((ref, id) {
  final items = ref.watch(porIdProvider);
  final actual = items[id];
  if (actual == null || actual.reclamado) return const [];
  final lista = actual.coincidencias.where((c) {
    final otro = items[c.itemId];
    return otro != null &&
        !otro.reclamado &&
        otro.encontrado != actual.encontrado;
  }).toList()
    ..sort((a, b) => b.puntaje.compareTo(a.puntaje));
  return List.unmodifiable(lista);
});

final busquedasProvider = NotifierProvider<Busquedas, Set<String>>(
  Busquedas.new,
);

class Busquedas extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  Future<Coincidencia?> buscar(String id) async {
    if (state.contains(id)) return null;
    state = Set.unmodifiable({...state, id});
    try {
      await ref.read(sincronizacionProvider.notifier).sincronizar();
      if (!ref.mounted) return null;
      final nuevo = ref.read(porIdProvider)[id];
      if (nuevo == null || nuevo.reclamado) return null;
      final candidatos = ref.read(itemsProvider);
      final resultados = await ref.read(buscarParesProvider)(nuevo, candidatos);
      if (!ref.mounted || resultados.isEmpty) return null;

      Coincidencia? mejor;
      await ref.read(reportesProvider.notifier).actualizar((datos) {
        final actual = datos.buscar(id);
        if (actual == null || actual.reclamado) return datos;
        final items = {for (final i in datos.items) i.id: i};
        // Otros reportes pudieron cambiar durante la consulta a la IA.
        final validas = <String, Coincidencia>{};
        for (final c in resultados) {
          final otro = items[c.itemId];
          if (otro == null ||
              otro.encontrado == actual.encontrado ||
              otro.reclamado) {
            continue;
          }
          validas.putIfAbsent(c.itemId, () => c);
        }
        if (validas.isEmpty) return datos;
        final lista = validas.values.toList()
          ..sort((a, b) => b.puntaje.compareTo(a.puntaje));
        mejor = lista.first;
        items[id] = actual.copyWith(
          coincidencias: [
            ...lista,
            ...actual.coincidencias.where(
              (c) => !validas.containsKey(c.itemId),
            ),
          ],
        );
        for (final c in lista) {
          final otro = items[c.itemId]!;
          items[otro.id] = otro.copyWith(
            coincidencias: [
              ...otro.coincidencias.where((x) => x.itemId != id),
              Coincidencia(itemId: id, puntaje: c.puntaje, motivo: c.motivo),
            ],
          );
        }
        return datos.copyWith(
          items: items.values.toList(),
          alertas: agregarAvisos(datos.alertas, actual, lista.take(1), items),
        );
      }, conservarSiFalla: true);
      return mejor;
    } catch (_) {
      // Una búsqueda fallida no invalida el reporte ya guardado.
      return null;
    } finally {
      if (ref.mounted) state = Set.unmodifiable(state.where((x) => x != id));
    }
  }
}
