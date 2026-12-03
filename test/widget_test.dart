import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('La app abre y permite ir a Perfil', (WidgetTester tester) async {
    await tester.pumpWidget(const PerdidosApp());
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
  });
}
