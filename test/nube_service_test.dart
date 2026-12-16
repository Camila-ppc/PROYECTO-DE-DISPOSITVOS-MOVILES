import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/screens/onboarding_screen.dart';
import 'package:ucb_perdidos/services/nube_service.dart';

Item objeto(String id, {String autorId = ''}) => Item(
      id: id,
      titulo: 'Termo azul',
      descripcion: 'Con sticker',
      lugar: 'Biblioteca',
      encontrado: true,
      autorId: autorId,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'ucb_onboarding_visto': true});
    NubeService.urlParaPruebas = 'https://demo.supabase.co/';
    NubeService.claveParaPruebas = 'sb_publishable_demo';
  });

  tearDown(() {
    NubeService.urlParaPruebas = null;
    NubeService.claveParaPruebas = null;
    NubeService.cliente = http.Client();
  });

  test('sin claves la nube no está disponible y no hace pedidos', () async {
    NubeService.urlParaPruebas = null;
    NubeService.claveParaPruebas = null;
    var pedidos = 0;
    NubeService.cliente = MockClient((_) async {
      pedidos++;
      return http.Response('[]', 200);
    });

    expect(NubeService.disponible, isFalse);
    expect(await NubeService.traer(), isNull);
    expect(await NubeService.subir([objeto('1')]), isFalse);
    expect(await NubeService.idAutor(), isEmpty);
    expect(pedidos, 0);
  });

  test('traer lee los reportes y salta los dañados', () async {
    late http.Request pedido;
    NubeService.cliente = MockClient((req) async {
      pedido = req;
      return http.Response(
        jsonEncode([
          {'data': objeto('1').toJson()},
          {'data': 'dañado'},
        ]),
        200,
      );
    });

    final items = await NubeService.traer();

    expect(items, isNotNull);
    expect(items!.map((i) => i.id), ['1']);
    expect(pedido.url.toString(),
        startsWith('https://demo.supabase.co/rest/v1/items'));
    expect(pedido.headers['apikey'], 'sb_publishable_demo');
    expect(pedido.headers.containsKey('Authorization'), isFalse);
  });

  test('subir manda un upsert con los reportes', () async {
    late http.Request pedido;
    NubeService.cliente = MockClient((req) async {
      pedido = req;
      return http.Response('', 201);
    });

    final ok = await NubeService.subir([objeto('1'), objeto('2')]);

    expect(ok, isTrue);
    expect(pedido.method, 'POST');
    expect(pedido.url.queryParameters['on_conflict'], 'id');
    expect(pedido.headers['Prefer'], contains('merge-duplicates'));
    final cuerpo = jsonDecode(pedido.body) as List;
    expect(cuerpo.map((f) => f['id']), ['1', '2']);
  });

  test('subirFoto devuelve el enlace público', () async {
    late http.Request pedido;
    NubeService.cliente = MockClient((req) async {
      pedido = req;
      return http.Response('{}', 200);
    });

    final url = await NubeService.subirFoto(Uint8List.fromList([1, 2, 3]),
        mime: 'image/png');

    expect(url,
        startsWith('https://demo.supabase.co/storage/v1/object/public/fotos/'));
    expect(url, endsWith('.png'));
    expect(pedido.url.path, startsWith('/storage/v1/object/fotos/'));
    expect(pedido.bodyBytes, [1, 2, 3]);
  });

  test('si falla la red devuelve null o false sin romper la app', () async {
    NubeService.cliente = MockClient((_) async => throw Exception('sin red'));

    expect(await NubeService.traer(), isNull);
    expect(await NubeService.subir([objeto('1')]), isFalse);
    expect(await NubeService.subirFoto(Uint8List.fromList([1])), isNull);
  });

  test('el id del celular se conserva entre llamadas', () async {
    final a = await NubeService.idAutor();
    final b = await NubeService.idAutor();

    expect(a, isNotEmpty);
    expect(b, a);
  });

  test('el autor del reporte sobrevive a JSON', () {
    final copia = Item.fromJson(objeto('1', autorId: 'd123').toJson());
    expect(copia.autorId, 'd123');
    expect(Item.fromJson({'id': '2'}).autorId, isEmpty);
  });

  testWidgets('el tutorial avanza hasta Empezar', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
          child: MaterialApp(home: OnboardingScreen(desdePerfil: true))),
    );
    expect(find.text('Encuentra lo que perdiste'), findsOneWidget);

    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('La IA hace el trabajo'), findsOneWidget);

    await tester.tap(find.text('Siguiente'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text('Te avisamos al instante'), findsOneWidget);
    expect(find.text('Empezar'), findsOneWidget);
  });
}
