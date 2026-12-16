import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/services/storage_service.dart';
import 'package:ucb_perdidos/services/preferencias_service.dart';

void main() {
  const clave = 'ucb_perdidos_datos_v1';
  const respaldo = 'ucb_perdidos_datos_respaldo_v1';
  Item objeto(String id) => Item(
      id: id, titulo: 'Llaves', descripcion: '', lugar: '', encontrado: true);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('recupera copia anterior si el principal está dañado', () async {
    expect(await StorageService.guardar([objeto('1')], []), isTrue);
    expect(
        await StorageService.guardar([objeto('1'), objeto('2')], []), isTrue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(clave, 'JSON inválido');
    final datos = await StorageService.cargar();
    expect(datos.recuperado, isTrue);
    expect(datos.items.single.id, '1');
    expect(await StorageService.guardar(datos.items, datos.alertas), isTrue);
    expect((await StorageService.cargar()).recuperado, isFalse);
  });
  test('no sobrescribe si las dos copias están dañadas', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(clave, 'mal');
    await prefs.setString(respaldo, 'mal');
    await expectLater(StorageService.cargar(), throwsFormatException);
    expect(await StorageService.guardar([objeto('1')], []), isFalse);
    expect(prefs.getString(clave), 'mal');
  });
  test('conserva el tema elegido', () async {
    expect(await PreferenciasService.guardarTema(ThemeMode.dark), isTrue);
    expect(await PreferenciasService.cargarTema(), ThemeMode.dark);
  });
}
