import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/providers/alertas_provider.dart';
import 'package:ucb_perdidos/providers/coincidencias_provider.dart';
import 'package:ucb_perdidos/providers/filtros_provider.dart';
import 'package:ucb_perdidos/providers/ocr_provider.dart';
import 'package:ucb_perdidos/providers/onboarding_provider.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/providers/tema_provider.dart';
import 'package:ucb_perdidos/services/storage_service.dart';

Item objeto(String id, {bool encontrado = false}) => Item(
      id: id,
      titulo: 'Cámara azul',
      descripcion: 'Canon',
      categoria: 'Electrónicos',
      lugar: 'Biblioteca',
      encontrado: encontrado,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
      'copyWith conserva JSON, fecha y listas inmutables y permite quitar foto',
      () {
    final lista = [const Coincidencia(itemId: '2', puntaje: 77)];
    final item = objeto('1')
        .copyWith(fotoPath: 'foto', autorId: 'autor', coincidencias: lista);
    lista.clear();
    expect(item.coincidencias.single.puntaje, 77);
    expect(item.coincidencias.clear, throwsUnsupportedError);
    expect(Item.fromJson(item.toJson()).copyWith().toJson(), item.toJson());
    expect(item.copyWith(fotoPath: null).fotoPath, isNull);
    expect(item.fotoPath, 'foto');
  });

  test('la cola espera el guardado anterior y rechaza ids duplicados',
      () async {
    final espera = Completer<bool>();
    final escrituras = <List<String>>[];
    final c = ProviderContainer.test(overrides: [
      guardarDatosProvider.overrideWithValue((items, alertas) async {
        escrituras.add(items.map((i) => i.id).toList());
        if (escrituras.length == 1) return espera.future;
        return true;
      }),
    ]);
    await c.read(reportesProvider.future);
    final reportes = c.read(reportesProvider.notifier);
    final primera = reportes.crear(objeto('1'));
    final segunda = reportes.crear(objeto('2'));
    await Future<void>.delayed(Duration.zero);
    expect(escrituras, [
      ['1']
    ]);
    espera.complete(true);
    expect(await primera, isTrue);
    expect(await segunda, isTrue);
    expect(await reportes.crear(objeto('2')), isFalse);
    expect(escrituras, [
      ['1'],
      ['2', '1']
    ]);
    expect(c.read(itemsProvider).clear, throwsUnsupportedError);
  });

  test('recupera el respaldo y no escribe si ambas copias son ilegibles',
      () async {
    await StorageService.guardar([objeto('a')], []);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ucb_perdidos_datos_v1', 'mal');
    final c = ProviderContainer.test();
    expect((await c.read(reportesProvider.future)).recuperado, isTrue);
    expect(c.read(itemsProvider).single.id, 'a');
    await prefs.setString('ucb_perdidos_datos_respaldo_v1', 'mal');
    c.invalidate(reportesProvider);
    await expectLater(c.read(reportesProvider.future), throwsFormatException);
    expect(c.read(reportesProvider).hasError, isTrue);
    expect(await c.read(reportesProvider.notifier).crear(objeto('b')), isFalse);
    expect(prefs.getString('ucb_perdidos_datos_v1'), 'mal');
  });

  test(
      'publica ambos tipos, valida pregunta y respuesta y filtra por OCR, tipo y categoría',
      () async {
    final c = ProviderContainer.test();
    for (final encontrado in [false, true]) {
      final suscripcion = c.listen(publicacionProvider, (_, __) {});
      final p = c.read(publicacionProvider.notifier);
      expect(suscripcion.read().titulo, isEmpty);
      p.editar(encontrado: encontrado);
      await p.siguiente();
      p.editar(titulo: 'Cámara azul', categoria: 'Electrónicos');
      await p.siguiente();
      if (encontrado) {
        p.editar(pregunta: '¿Modelo?');
        expect(await p.siguiente(), isNull);
        expect(suscripcion.read().error, ErrorCampo.respuesta);
        p.editar(respuesta: 'R5');
      }
      final id = await p.siguiente();
      expect(id, isNotNull);
      expect(await p.siguiente(), isNull);
      suscripcion.close();
      await c.pump();
    }
    expect((await StorageService.cargar()).items.length, 2);
    await c
        .read(reportesProvider.notifier)
        .crear(objeto('3').copyWith(textoOcr: 'UCB777'));
    final f = c.read(filtrosProvider.notifier);
    f.buscar('camara');
    f.categoria('Electrónicos');
    f.tipo(TipoReporte.encontrados);
    expect(c.read(filtradosProvider).single.respuesta, 'R5');
    f.tipo(TipoReporte.perdidos);
    f.buscar('ucb777');
    expect(c.read(filtradosProvider).single.id, '3');
    f.categoria('Otros');
    expect(c.read(filtradosProvider), isEmpty);
    f.limpiar();
    expect(c.read(filtradosProvider), hasLength(3));
  });

  test('sin red genera pares recíprocos, un aviso y reclamos verificados',
      () async {
    final c = ProviderContainer.test(overrides: [
      nubeActivaProvider.overrideWithValue(false),
      traerProvider.overrideWithValue(() async => fail('No debe usar la red')),
    ]);
    final r = c.read(reportesProvider.notifier);
    await r.crear(objeto('1'));
    await r.crear(objeto('2', encontrado: true)
        .copyWith(pregunta: '¿Color?', respuesta: 'azul'));
    final buscar = c.read(busquedasProvider.notifier).buscar;
    expect((await buscar('2'))?.puntaje, 100);
    await buscar('2');
    expect(c.read(coincidenciasProvider).single.perdido.id, '1');
    expect(c.read(pendientesProvider), 1);
    await c.read(marcarLeidasProvider)();
    expect(c.read(pendientesProvider), 0);
    expect((await StorageService.cargar()).alertas.single.leida, isTrue);
    c.listen(reclamoProvider('2'), (_, __) {});
    final verificar = c.read(reclamoProvider('2').notifier).verificar;
    expect(await verificar('rojo'), ResultadoReclamo.incorrecto);
    expect(c.read(coincidenciasProvider), isNotEmpty);
    expect(await verificar('Azúl'), ResultadoReclamo.verificado);
    expect(c.read(coincidenciasProvider), isEmpty);
    expect(c.read(relacionadasProvider('1')), isEmpty);
    expect((await StorageService.cargar()).buscar('2')!.reclamado, isTrue);
  });

  test('un reclamo fallido no altera el reporte, el siguiente se guarda',
      () async {
    final original = objeto('2', encontrado: true);
    var intentos = 0;
    final c = ProviderContainer.test(overrides: [
      cargarDatosProvider
          .overrideWithValue(() async => DatosGuardados([original], [])),
      guardarDatosProvider.overrideWithValue((_, __) async {
        if (++intentos == 1) throw Exception('disco');
        return true;
      }),
    ]);
    await c.read(reportesProvider.future);
    c.listen(reclamoProvider('2'), (_, __) {});
    final verificar = c.read(reclamoProvider('2').notifier).verificar;
    expect(await verificar(''), ResultadoReclamo.fallo);
    expect(c.read(itemsProvider).single.reclamado, isFalse);
    expect(await verificar(''), ResultadoReclamo.verificado);
    expect(original.reclamado, isFalse);
  });

  test('descarta candidatos reclamados mientras la búsqueda está en curso',
      () async {
    final respuesta = Completer<List<Coincidencia>>();
    final otro = objeto('b', encontrado: true);
    final c = ProviderContainer.test(overrides: [
      cargarDatosProvider.overrideWithValue(
          () async => DatosGuardados([objeto('a'), otro], [])),
      buscarParesProvider.overrideWithValue((_, __) => respuesta.future),
    ]);
    await c.read(reportesProvider.future);
    final busqueda = c.read(busquedasProvider.notifier).buscar('a');
    await Future<void>.delayed(Duration.zero);
    expect(c.read(busquedasProvider), contains('a'));
    await c.read(reportesProvider.notifier).reclamar(otro);
    respuesta.complete([const Coincidencia(itemId: 'b', puntaje: 100)]);
    expect(await busqueda, isNull);
    expect(c.read(busquedasProvider), isEmpty);
    expect(c.read(alertasProvider), isEmpty);
  });

  test('OCR aislado por flujo, la IA falla y reintenta sin borrar la edición',
      () async {
    var lecturas = 0;
    var intentos = 0;
    final c = ProviderContainer.test(overrides: [
      iaActivaProvider.overrideWithValue(true),
      ocrDisponibleProvider.overrideWithValue(true),
      elegirFotoProvider.overrideWithValue((_, {required publicacion}) async =>
          XFile(publicacion ? 'foto' : 'otra')),
      leerTextoProvider.overrideWithValue((ruta) async {
        lecturas++;
        return 'OCR $ruta';
      }),
      describirFotoProvider.overrideWithValue((foto, {textoOcr = ''}) async {
        expect(textoOcr, 'OCR foto');
        if (++intentos == 1) throw Exception('sin conexión');
        return {
          'titulo': 'sugerencia',
          'descripcion': 'rojo',
          'categoria': 'Ropa'
        };
      }),
      guardarFotoProvider.overrideWithValue((foto) async => foto?.path),
    ]);
    final formulario = c.listen(publicacionProvider, (_, __) {});
    final independiente = ocrProvider(FlujoOcr.independiente);
    c.listen(independiente, (_, __) {});
    final lector = c.read(independiente.notifier);
    await lector.seleccionar(ImageSource.camera);
    await lector.reconocer();
    final p = c.read(publicacionProvider.notifier);
    p.editar(encontrado: false);
    await p.tomarFoto(ImageSource.gallery);
    await p.siguiente();
    await Future<void>.delayed(Duration.zero);
    expect(formulario.read().estadoIa, contains('no pudo analizar'));
    p.editar(titulo: 'manual');
    await p.autocompletar();
    expect(formulario.read().titulo, 'manual');
    expect(formulario.read().descripcion, 'rojo');
    await p.siguiente();
    final guardar = p.siguiente();
    expect(await p.siguiente(), isNull);
    expect(await guardar, isNotNull);
    expect(c.read(itemsProvider).single.textoOcr, 'OCR foto');
    expect(c.read(independiente).texto, 'OCR otra');
    expect(lecturas, 2);
    formulario.close();
    await c.pump();
    expect(c.read(publicacionProvider).titulo, isEmpty);
    expect(c.read(fotoPublicacionProvider).foto, isNull);
  });

  test('un borrador abandonado ignora un resultado tardío de OCR', () async {
    final lectura = Completer<String>();
    final c = ProviderContainer.test(overrides: [
      ocrDisponibleProvider.overrideWithValue(true),
      elegirFotoProvider
          .overrideWithValue((_, {required publicacion}) async => XFile('a')),
      leerTextoProvider.overrideWithValue((_) => lectura.future),
    ]);
    final formulario = c.listen(publicacionProvider, (_, __) {});
    await c.read(publicacionProvider.notifier).tomarFoto(ImageSource.gallery);
    expect(c.read(fotoPublicacionProvider).leyendo, isTrue);
    formulario.close();
    await c.pump();
    lectura.complete('viejo');
    await c.pump();
    expect(c.read(fotoPublicacionProvider).texto, isEmpty);
  });

  test('el tutorial y el tema sobreviven a reinicios', () async {
    final c = ProviderContainer.test();
    expect(await c.read(onboardingVistoProvider.future), isFalse);
    await c.read(onboardingProvider.notifier).terminar();
    expect(c.read(onboardingVistoProvider).value, isTrue);
    expect(await c.read(temaProvider.future), ThemeMode.system);
    await c.read(temaProvider.notifier).cambiar(ThemeMode.dark);
    final siguiente = ProviderContainer.test();
    expect(await siguiente.read(onboardingVistoProvider.future), isTrue);
    expect(await siguiente.read(temaProvider.future), ThemeMode.dark);
    for (final modo in [ThemeMode.light, ThemeMode.system]) {
      expect(await siguiente.read(temaProvider.notifier).cambiar(modo), isTrue);
      expect(siguiente.read(temaProvider).value, modo);
    }
  });
}
