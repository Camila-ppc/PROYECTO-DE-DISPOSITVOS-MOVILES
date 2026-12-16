import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/main.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/services/nube_service.dart';
import 'package:ucb_perdidos/services/storage_service.dart';

void main() {
  setUp(() =>
      SharedPreferences.setMockInitialValues({'ucb_onboarding_visto': true}));

  testWidgets(
      'Inicio recupera perdidos y encontrados de Supabase sin datos locales',
      (tester) async {
    final cliente = NubeService.cliente;
    addTearDown(() {
      NubeService.cliente = cliente;
      NubeService.urlParaPruebas = null;
      NubeService.claveParaPruebas = null;
    });
    NubeService.urlParaPruebas = 'https://demo.supabase.co';
    NubeService.claveParaPruebas = 'prueba';
    final solicitudes = <String>[];
    NubeService.cliente = MockClient((peticion) async {
      solicitudes.add('${peticion.method} ${peticion.url.path}');
      return http.Response.bytes(
          utf8.encode(jsonEncode([
            for (final encontrado in [false, true])
              {
                'data': {
                  'id': encontrado ? 'e' : 'p',
                  'titulo':
                      encontrado ? 'Llaves encontradas' : 'Cámara perdida',
                  'encontrado': encontrado,
                  'fecha': '2026-01-03T09:30:00.000',
                }
              }
          ])),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    await tester.pumpWidget(const ProviderScope(child: PerdidosApp()));
    await tester.pumpAndSettle();
    expect(solicitudes, ['GET /rest/v1/items']);
    expect(find.text('1 Perdidos activos'), findsOneWidget);
    expect(find.text('1 Encontrados activos'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Llaves encontradas'), 150,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Cámara perdida'), findsOneWidget);
    expect(find.text('Llaves encontradas'), findsOneWidget);
    expect((await StorageService.cargar()).items, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'avisa cuando falla la nube y recupera los reportes al reconectar',
      (tester) async {
    var enLinea = false;
    await tester.pumpWidget(ProviderScope(overrides: [
      nubeActivaProvider.overrideWithValue(true),
      traerProvider.overrideWithValue(() async => enLinea
          ? [
              Item(
                  id: 'a',
                  titulo: 'Lentes',
                  descripcion: '',
                  lugar: '',
                  encontrado: false),
            ]
          : null),
    ], child: const PerdidosApp()));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('No se pudo consultar Supabase'), findsOneWidget);
    expect(find.text('Todavía no hay reportes'), findsNothing);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Datos compartidos'), findsNothing);
    enLinea = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Datos compartidos'), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('1 Perdidos activos'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('La app abre y permite ir a Perfil', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PerdidosApp()));
    await tester.pumpAndSettle();

    expect(find.text('UCB Perdidos'), findsOneWidget);
    expect(find.text('Perdidos'), findsOneWidget);
    expect(find.text('Encontrados'), findsOneWidget);
    final destinos = tester.widgetList<NavigationDestination>(
      find.byType(NavigationDestination),
    );
    expect(destinos.map((destino) => destino.label),
        ['Inicio', 'Coincidencias', 'Perfil']);

    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SwitchListTile, 'Modo oscuro'), findsOneWidget);
    expect(find.text('Solo en este teléfono'), findsOneWidget);
  });

  testWidgets(
      'primera ejecución, modo oscuro y reapertura del tutorial desde Perfil',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: PerdidosApp()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Encuentra lo que perdiste'), findsOneWidget);
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    expect(find.text('UCB Perdidos'), findsOneWidget);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modo oscuro'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark);
    await tester.tap(find.text('Ver tutorial'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Encuentra lo que perdiste'), findsOneWidget);
    await tester.tap(find.text('Omitir'));
    await tester.pumpAndSettle();
    expect(find.text('Modo oscuro'), findsOneWidget);
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    expect(find.text('UCB Perdidos'), findsOneWidget);
  });
}
