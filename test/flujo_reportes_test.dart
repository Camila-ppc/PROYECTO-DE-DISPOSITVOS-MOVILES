import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/main.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/screens/publish_screen.dart';
import 'package:ucb_perdidos/services/ia_service.dart';
import 'package:ucb_perdidos/services/storage_service.dart';

Future<void> tocar(WidgetTester tester, String etiqueta) async {
  final objetivo = find.text(etiqueta);
  if (objetivo.evaluate().isEmpty) {
    await tester.scrollUntilVisible(objetivo, 150,
        scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(objetivo);
  await tester.pumpAndSettle();
  await tester.tap(objetivo);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'ucb_onboarding_visto': true});
    IaService.claveParaPruebas = '';
  });
  tearDown(() => IaService.claveParaPruebas = null);

  for (final brillo in Brightness.values) {
    testWidgets(
        'publica y recupera el reporte con letra grande en ${brillo.name}',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brillo;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await StorageService.guardar([
        Item(
          id: 'perdido',
          titulo: 'Mochila azul perdida',
          descripcion: 'Bolsillo delantero y cierre negro',
          lugar: 'Biblioteca',
          encontrado: false,
        ),
      ], []);
      await tester.pumpWidget(const ProviderScope(child: PerdidosApp()));
      await tester.pumpAndSettle();
      await tocar(tester, 'Publicar');
      await tocar(tester, 'Continuar a datos');
      expect(find.text('Elegí «Lo perdí» o «Lo encontré».'), findsOneWidget);
      await tocar(tester, 'Lo encontré');
      await tocar(tester, 'Continuar a datos');
      await tocar(tester, 'Continuar a lugar');
      expect(find.text('Escribí el nombre del objeto.'), findsOneWidget);
      final titulo = find.widgetWithText(TextField, 'Nombre del objeto');
      final descripcion =
          find.widgetWithText(TextField, 'Descripción (opcional)');
      await tester.enterText(titulo, 'Mochila azul encontrada');
      await tester.ensureVisible(descripcion);
      await tester.enterText(descripcion, 'Bolsillo delantero y cierre negro');
      await tocar(tester, 'Continuar a lugar');
      await tester.enterText(
          find.widgetWithText(TextField, 'Lugar (opcional)'), 'Biblioteca');

      // El botón Atrás del sistema y el del formulario conservan el borrador.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Mochila azul encontrada'), findsOneWidget);
      expect(find.text('Bolsillo delantero y cierre negro'), findsOneWidget);
      await tocar(tester, 'Atrás');
      expect(
          tester
              .widget<ChoiceChip>(
                  find.widgetWithText(ChoiceChip, 'Lo encontré'))
              .selected,
          isTrue);
      await tocar(tester, 'Continuar a datos');
      await tocar(tester, 'Continuar a lugar');
      expect(find.text('Biblioteca'), findsWidgets);
      await tocar(tester, 'Publicar reporte');
      expect(find.text('Posible coincidencia'), findsOneWidget);
      expect(find.textContaining('% de similitud'), findsOneWidget);
      expect(find.textContaining('En común'), findsOneWidget);
      await tocar(tester, 'Cerrar');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const ProviderScope(child: PerdidosApp()));
      await tester.pumpAndSettle();
      final buscador = find.widgetWithText(TextField, 'Buscar un objeto');
      await tester.enterText(buscador, 'paraguas');
      await tocar(tester, 'Perdidos');
      await tocar(tester, 'Todas las categorías');
      await tocar(tester, 'Ropa');
      await tester.scrollUntilVisible(find.text('No hay resultados'), 150,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('No hay resultados'), findsOneWidget);
      await tocar(tester, 'Limpiar filtros');

      expect(tester.widget<TextField>(buscador).controller!.text, isEmpty);
      await tester.scrollUntilVisible(find.text('Todas las categorías'), 150,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Todas las categorías'), findsOneWidget);
      await tocar(tester, 'Encontrados');
      expect(find.text('Mochila azul perdida'), findsNothing);
      await tocar(tester, 'Mochila azul encontrada');
      expect(find.text('Bolsillo delantero y cierre negro'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Mochila azul perdida'), findsOneWidget);
      expect(find.text('Mochila azul encontrada'), findsOneWidget);
      await tocar(tester, 'Abrir reporte perdido');
      expect(
          find.widgetWithText(AppBar, 'Mochila azul perdida'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('un guardado fallido permite reintentar con el mismo borrador',
      (tester) async {
    final intentos = <Item>[];
    await tester.pumpWidget(ProviderScope(
        overrides: [
          guardarDatosProvider.overrideWithValue((items, avisos) async {
            intentos.add(items.single);
            return intentos.length == 2;
          }),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<String>(
                  builder: (_) => const PublishScreen(),
                ),
              ),
              child: const Text('Abrir publicación'),
            ),
          ),
        )));
    await tocar(tester, 'Abrir publicación');
    await tocar(tester, 'Lo perdí');
    await tocar(tester, 'Continuar a datos');
    expect(find.textContaining('Gemini está desactivado'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextField, 'Nombre del objeto'), 'Llaves');
    await tocar(tester, 'Continuar a lugar');
    final lugar = find.widgetWithText(TextField, 'Lugar (opcional)');
    await tester.enterText(lugar, 'Bloque A');
    await tocar(tester, 'Publicar reporte');
    expect(find.text('Bloque A'), findsOneWidget);
    await tocar(tester, 'Reintentar publicación');
    expect(intentos.map((item) => item.titulo), ['Llaves', 'Llaves']);
    expect(intentos.map((item) => item.lugar), ['Bloque A', 'Bloque A']);
    expect(intentos.first.id, intentos.last.id);
    expect(find.text('Abrir publicación'), findsOneWidget);
  });
}
