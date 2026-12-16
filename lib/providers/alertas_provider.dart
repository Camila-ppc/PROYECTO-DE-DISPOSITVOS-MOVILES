import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ucb_perdidos/models/alerta.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/services/match_service.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';

final alertasProvider = Provider(
  (ref) =>
      ref.watch(reportesProvider.select((datos) => datos.value?.alertas)) ??
      const <Alerta>[],
);

final pendientesProvider = Provider(
  (ref) => ref.watch(alertasProvider).where((a) => !a.leida).length,
);

final marcarLeidasProvider = Provider((ref) {
  final reportes = ref.watch(reportesProvider.notifier);
  return () => reportes.actualizar((datos) {
        if (datos.alertas.every((a) => a.leida)) return datos;
        return datos.copyWith(
          alertas: [
            for (final a in datos.alertas)
              a.leida ? a : a.copyWith(leida: true),
          ],
        );
      }, conservarSiFalla: true);
});

/// Mismo criterio para una búsqueda local y una coincidencia recibida.
List<Alerta> agregarAvisos(
  List<Alerta> anteriores,
  Item mio,
  Iterable<Coincidencia> nuevas,
  Map<String, Item> porId,
) {
  if (mio.reclamado) return anteriores;
  final mensajes =
      anteriores.where((a) => a.itemId == mio.id).map((a) => a.mensaje).toSet();
  final avisos = <Alerta>[];
  for (final c in nuevas) {
    final otro = porId[c.itemId];
    if (c.puntaje < MatchService.umbralAlerta ||
        otro == null ||
        otro.reclamado ||
        otro.encontrado == mio.encontrado) {
      continue;
    }
    final mensaje = '"${mio.titulo}" podría ser "${otro.titulo}"';
    if (!mensajes.add(mensaje)) continue;
    avisos.add(
      Alerta(
        id: '${DateTime.now().microsecondsSinceEpoch}${avisos.length}',
        mensaje: mensaje,
        itemId: mio.id,
        puntaje: c.puntaje,
      ),
    );
  }
  return avisos.isEmpty ? anteriores : [...avisos, ...anteriores];
}
