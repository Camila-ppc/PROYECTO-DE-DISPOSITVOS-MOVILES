import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ucb_perdidos/services/ia_service.dart';

String _respuestaGemini(Map<String, String> datos) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode(datos)},
            ],
          },
        },
      ],
    });

void main() {
  final foto = XFile.fromData(
    Uint8List.fromList([1, 2, 3]),
    mimeType: 'image/png',
    name: 'foto.png',
  );

  tearDown(() {
    IaService.claveParaPruebas = null;
    IaService.openAIParaPruebas = null;
    IaService.cliente = http.Client();
  });

  test('envía foto y texto OCR a Gemini y devuelve título y descripción',
      () async {
    IaService.claveParaPruebas = 'sk-prueba';
    late http.Request enviada;
    IaService.cliente = MockClient((req) async {
      enviada = req;
      return http.Response(
        _respuestaGemini({
          'titulo': 'Mochila azul',
          'descripcion': 'Marca Totto, con llavero.'
        }),
        200,
      );
    });

    final r = await IaService.describirFoto(foto, textoOcr: 'TOTTO');

    expect(r['titulo'], 'Mochila azul');
    expect(r['descripcion'], 'Marca Totto, con llavero.');
    expect(enviada.headers['x-goog-api-key'], 'sk-prueba');
    expect(enviada.url.path, contains(':generateContent'));
    expect(enviada.body, contains('"mimeType":"image/png"'));
    expect(enviada.body, contains(base64Encode([1, 2, 3])));
    expect(enviada.body, contains('TOTTO'));
  });

  test('sin API key avisa cómo configurarla', () async {
    IaService.claveParaPruebas = '';
    expect(
      () => IaService.describirFoto(foto),
      throwsA(isA<IaException>()
          .having((e) => e.mensaje, 'mensaje', contains('GEMINI_API_KEY'))),
    );
  });

  test('traduce errores de Gemini a mensajes claros', () {
    expect(() => IaService.interpretar(403, ''), throwsA(isA<IaException>()));
    expect(
        () => IaService.interpretar(
            400, '{"error":{"message":"API key not valid"}}'),
        throwsA(isA<IaException>().having(
            (e) => e.mensaje, 'mensaje', contains('API key not valid'))));
    expect(() => IaService.interpretar(429, ''), throwsA(isA<IaException>()));
    expect(() => IaService.interpretar(500, ''), throwsA(isA<IaException>()));
    expect(() => IaService.interpretar(200, '{"candidates": []}'),
        throwsA(isA<IaException>()));
  });

  test('OpenAI opcional envía imagen y OCR, y acepta consultas de solo texto',
      () async {
    IaService.claveParaPruebas = '';
    IaService.openAIParaPruebas = 'prueba';
    final solicitudes = <http.Request>[];
    IaService.cliente = MockClient((req) async {
      solicitudes.add(req);
      final contenido = solicitudes.length == 1
          ? {'titulo': 'Termo', 'categoria': 'Otros'}
          : {'coincide': true};
      return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': jsonEncode(contenido)}
              },
            ],
          }),
          200);
    });
    expect(IaService.nombre, 'OpenAI');
    expect((await IaService.describirFoto(foto, textoOcr: 'UCB'))['titulo'],
        'Termo');
    final texto = await IaService.generarJson(
        sistema: 'Devuelve JSON', usuario: 'Comparar');
    expect(jsonDecode(texto)['coincide'], isTrue);
    expect(solicitudes, hasLength(2));
    expect(solicitudes.first.body, contains('data:image/png;base64,'));
    expect(solicitudes.first.body, contains('UCB'));
    expect(solicitudes.last.body, isNot(contains('image_url')));
    for (final req in solicitudes) {
      expect(req.url.host, 'api.openai.com');
      expect(req.headers.containsKey('x-goog-api-key'), isFalse);
      expect(req.headers.containsKey('Authorization'), isTrue);
    }
  });
}
