import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/providers/alertas_provider.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/providers/sincronizacion_provider.dart';
import 'package:ucb_perdidos/services/storage_service.dart';

Item reporte(String id, {bool encontrado = false}) => Item(
    id: id,
    titulo: 'Mochila',
    descripcion: '',
    lugar: 'UCB',
    encontrado: encontrado,
    autorId: encontrado ? 'externo' : 'mio');

void main() {
  testWidgets(
      'dos oyentes comparten un ciclo de 5 s y la descarga no se solapa',
      (tester) async {
    var descargas = 0;
    final primera = Completer<List<Item>?>();
    final c = ProviderContainer.test(overrides: [
      nubeActivaProvider.overrideWithValue(true),
      autorProvider.overrideWith((_) async => 'mio'),
      cargarDatosProvider.overrideWithValue(() async => DatosGuardados([], [])),
      traerProvider.overrideWithValue(() async {
        descargas++;
        if (descargas == 1) return primera.future;
        return [];
      }),
    ]);
    final a = c.listen(sincronizacionProvider.notifier, (_, __) {});
    final b = c.listen(sincronizacionProvider.notifier, (_, __) {});
    expect(identical(a.read(), b.read()), isTrue);
    await tester.pump();
    expect(descargas, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(descargas, 1);
    primera.complete([]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(descargas, 2);
    a.close();
    await tester.pump(const Duration(seconds: 5));
    expect(descargas, 3);
    b.close();
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    expect(descargas, 3);
  });

  testWidgets('sin configuración no descarga ni inicia temporizador',
      (tester) async {
    var llamadas = 0;
    final c = ProviderContainer.test(overrides: [
      nubeActivaProvider.overrideWithValue(false),
      traerProvider.overrideWithValue(() async {
        llamadas++;
        return [];
      }),
    ]);
    c.listen(sincronizacionProvider, (_, __) {});
    await c.read(sincronizacionProvider.notifier).sincronizar();
    expect(c.read(sincronizacionProvider), EstadoNube.local);
    await tester.pump(const Duration(seconds: 20));
    expect(llamadas, 0);
  });

  test(
      'mezcla conflictos, notifica al autor una vez y reintenta las subidas fallidas',
      () async {
    final local = reporte('a').copyWith(fotoPath: 'foto', titulo: 'Mi mochila');
    final otro = reporte('b', encontrado: true);
    final tercero = reporte('c', encontrado: true);
    final servidor = local.copyWith(titulo: 'Otra versión', coincidencias: [
      const Coincidencia(itemId: 'b', puntaje: 80),
      const Coincidencia(itemId: 'c', puntaje: 60),
    ]);
    List<Item>? remotos;
    final subidos = <List<Item>>[];
    var guardados = 0;
    final c = ProviderContainer.test(overrides: [
      nubeActivaProvider.overrideWithValue(true),
      autorProvider.overrideWith((_) async => 'mio'),
      cargarDatosProvider
          .overrideWithValue(() async => DatosGuardados([local], [])),
      guardarDatosProvider.overrideWithValue((_, __) async {
        guardados++;
        return true;
      }),
      traerProvider.overrideWithValue(() async => remotos),
      subirProvider.overrideWithValue((datos) async {
        subidos.add(datos);
        if (subidos.length == 1) return false;
        remotos = [datos.single, otro, tercero];
        return true;
      }),
    ]);
    await c.read(reportesProvider.future);
    final nube = c.listen(sincronizacionProvider.notifier, (_, __) {}).read();
    await nube.sincronizar();
    expect(c.read(sincronizacionProvider), EstadoNube.errorDescarga);
    expect(subidos, isEmpty);
    remotos = [servidor, otro, tercero];
    await nube.sincronizar();
    expect(c.read(sincronizacionProvider), EstadoNube.pendiente);
    expect(c.read(pendientesProvider), 1);
    expect(c.read(alertasProvider).single.itemId, 'a');
    expect(c.read(porIdProvider)['a']!.titulo, 'Mi mochila');
    expect(subidos.single.single.fotoPath, 'foto');
    expect(subidos.single.single.coincidencias, hasLength(2));
    await nube.sincronizar();
    await nube.sincronizar();
    expect(subidos, hasLength(2));
    expect(c.read(sincronizacionProvider), EstadoNube.sincronizado);
    expect(guardados, 1);
    expect(c.read(alertasProvider), hasLength(1));
    // Después de una subida confirmada, manda la versión remota.
    remotos = [servidor.copyWith(reclamado: true), otro, tercero];
    await nube.sincronizar();
    expect(c.read(porIdProvider)['a']!.reclamado, isTrue);
    expect(c.read(porIdProvider)['a']!.titulo, 'Otra versión');
    expect(subidos, hasLength(2));
    expect(guardados, 2);
  });

  test('una descarga que termina tras cerrar el contenedor no persiste nada',
      () async {
    final pendiente = Completer<List<Item>?>();
    var guardados = 0;
    final c = ProviderContainer(overrides: [
      nubeActivaProvider.overrideWithValue(true),
      autorProvider.overrideWith((_) async => 'mio'),
      cargarDatosProvider.overrideWithValue(() async => DatosGuardados([], [])),
      guardarDatosProvider.overrideWithValue((_, __) async {
        guardados++;
        return true;
      }),
      traerProvider.overrideWithValue(() => pendiente.future),
    ]);
    await c.read(reportesProvider.future);
    final nube = c.listen(sincronizacionProvider.notifier, (_, __) {}).read();
    final ciclo = nube.sincronizar();
    await Future<void>.delayed(Duration.zero);
    c.dispose();
    pendiente.complete([reporte('1')]);
    await ciclo;
    expect(guardados, 0);
  });
}
