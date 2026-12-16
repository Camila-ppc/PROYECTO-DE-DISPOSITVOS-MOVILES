import 'categorias.dart';

/// Posible coincidencia entre un objeto perdido y uno encontrado.
class Coincidencia {
  final String itemId; // el OTRO objeto
  final int puntaje; // 0 a 100
  final String motivo;

  const Coincidencia({
    required this.itemId,
    required this.puntaje,
    this.motivo = '',
  });

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'puntaje': puntaje,
        'motivo': motivo,
      };

  factory Coincidencia.fromJson(Map<String, dynamic> j) => Coincidencia(
        itemId: j['itemId'].toString(),
        puntaje: (j['puntaje'] as num).toInt(),
        motivo: (j['motivo'] ?? '').toString(),
      );
}

class Item {
  final String id;
  final String titulo;
  final String descripcion;
  final String lugar;
  final bool encontrado; // true = lo encontraron, false = lo perdieron
  final String? fotoPath;
  final DateTime fecha;
  final String? pregunta; // verificación del dueño
  final String? respuesta;
  final String textoOcr; // texto leído en la foto con ML Kit
  final String categoria;
  final String autorId; // celular que lo publicó (avisos entre celulares)
  final bool reclamado;
  final String autorNombre; // quién publicó
  final String autorContacto; // celular o correo de quien publicó
  final String reclamadoPor; // nombre y contacto de quien reclamó
  final List<Coincidencia> coincidencias;

  Item({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.lugar,
    required this.encontrado,
    this.fotoPath,
    this.pregunta,
    this.respuesta,
    this.textoOcr = '',
    this.categoria = 'Otros',
    this.autorId = '',
    this.reclamado = false,
    this.autorNombre = '',
    this.autorContacto = '',
    this.reclamadoPor = '',
    List<Coincidencia>? coincidencias,
    DateTime? fecha,
  })  : fecha = fecha ?? DateTime.now(),
        coincidencias = List.unmodifiable(
          coincidencias ?? const <Coincidencia>[],
        );

  // Distingue entre conservar un campo opcional y borrarlo con null.
  static const _conservar = Object();

  Item copyWith({
    String? id,
    String? titulo,
    String? descripcion,
    String? lugar,
    bool? encontrado,
    Object? fotoPath = _conservar,
    DateTime? fecha,
    Object? pregunta = _conservar,
    Object? respuesta = _conservar,
    String? textoOcr,
    String? categoria,
    String? autorId,
    bool? reclamado,
    String? autorNombre,
    String? autorContacto,
    String? reclamadoPor,
    List<Coincidencia>? coincidencias,
  }) =>
      Item(
        id: id ?? this.id,
        titulo: titulo ?? this.titulo,
        descripcion: descripcion ?? this.descripcion,
        lugar: lugar ?? this.lugar,
        encontrado: encontrado ?? this.encontrado,
        fotoPath: identical(fotoPath, _conservar)
            ? this.fotoPath
            : fotoPath as String?,
        fecha: fecha ?? this.fecha,
        pregunta: identical(pregunta, _conservar)
            ? this.pregunta
            : pregunta as String?,
        respuesta: identical(respuesta, _conservar)
            ? this.respuesta
            : respuesta as String?,
        textoOcr: textoOcr ?? this.textoOcr,
        categoria: categoria ?? this.categoria,
        autorId: autorId ?? this.autorId,
        reclamado: reclamado ?? this.reclamado,
        autorNombre: autorNombre ?? this.autorNombre,
        autorContacto: autorContacto ?? this.autorContacto,
        reclamadoPor: reclamadoPor ?? this.reclamadoPor,
        coincidencias: coincidencias ?? this.coincidencias,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'titulo': titulo,
        'descripcion': descripcion,
        'lugar': lugar,
        'encontrado': encontrado,
        'fotoPath': fotoPath,
        'fecha': fecha.toIso8601String(),
        'pregunta': pregunta,
        'respuesta': respuesta,
        'textoOcr': textoOcr,
        'categoria': categoria,
        'autorId': autorId,
        'reclamado': reclamado,
        'autorNombre': autorNombre,
        'autorContacto': autorContacto,
        'reclamadoPor': reclamadoPor,
        'coincidencias': [for (final c in coincidencias) c.toJson()],
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        id: j['id'].toString(),
        titulo: (j['titulo'] ?? '').toString(),
        descripcion: (j['descripcion'] ?? '').toString(),
        lugar: (j['lugar'] ?? '').toString(),
        encontrado: j['encontrado'] == true,
        fotoPath: j['fotoPath'] as String?,
        fecha: DateTime.tryParse((j['fecha'] ?? '').toString()),
        pregunta: j['pregunta'] as String?,
        respuesta: j['respuesta'] as String?,
        textoOcr: (j['textoOcr'] ?? '').toString(),
        categoria: categoriaValida(j['categoria'] as String?),
        autorId: (j['autorId'] ?? '').toString(),
        reclamado: j['reclamado'] == true,
        autorNombre: (j['autorNombre'] ?? '').toString(),
        autorContacto: (j['autorContacto'] ?? '').toString(),
        reclamadoPor: (j['reclamadoPor'] ?? '').toString(),
        coincidencias: [
          for (final c in (j['coincidencias'] as List? ?? const []))
            Coincidencia.fromJson(c as Map<String, dynamic>),
        ],
      );
}
