import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../services/ia_service.dart';
import '../services/nube_service.dart';
import '../services/ocr_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/foto.dart';
import '../widgets/icono_destacado.dart';
import '../widgets/tarjeta.dart';

class PublishScreen extends StatefulWidget {
  final Future<bool> Function(Item) onGuardar;

  const PublishScreen({super.key, required this.onGuardar});

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _titulo = TextEditingController();
  final _desc = TextEditingController();
  final _lugar = TextEditingController();
  final _pregunta = TextEditingController();
  final _respuesta = TextEditingController();
  final _focoTitulo = FocusNode();
  final _focoPregunta = FocusNode();
  final _focoRespuesta = FocusNode();
  final _selector = ImagePicker();
  final _id = DateTime.now().microsecondsSinceEpoch.toString();

  int _paso = 0;
  bool? _encontrado;
  String? _categoria;
  XFile? _foto;
  String? _rutaGuardada;
  Future<String>? _lecturaOcr;
  String _textoOcr = '';
  bool _eligiendoFoto = false;
  bool _leyendoTexto = false;
  bool _cargandoIa = false;
  bool _iaIntentada = false;
  bool _guardando = false;
  bool _mostrarError = false;
  String? _errorFoto;
  String? _estadoIa;
  String? _errorGuardado;

  bool get _sinPregunta => _pregunta.text.trim().isEmpty;
  bool get _sinRespuesta => _respuesta.text.trim().isEmpty;

  @override
  void dispose() {
    _titulo.dispose();
    _desc.dispose();
    _lugar.dispose();
    _pregunta.dispose();
    _respuesta.dispose();
    _focoTitulo.dispose();
    _focoPregunta.dispose();
    _focoRespuesta.dispose();
    super.dispose();
  }

  Future<void> _tomarFoto(ImageSource fuente) async {
    if (_eligiendoFoto) return;
    setState(() {
      _eligiendoFoto = true;
      _errorFoto = null;
    });
    try {
      final foto = await _selector.pickImage(
        source: fuente,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      if (foto == null || !mounted) return;
      setState(() {
        _foto = foto;
        _rutaGuardada = null;
        _textoOcr = '';
        _lecturaOcr = null;
        _leyendoTexto = OcrService.disponible;
        _iaIntentada = false;
        _cargandoIa = false;
        _estadoIa = null;
      });
      if (OcrService.disponible) _lecturaOcr = _leerTexto(foto);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorFoto = error.code.startsWith('camera_access')
            ? 'Habilitá la cámara en Ajustes o elegí una foto de la galería.'
            : 'No se pudo abrir la foto. Probá de nuevo o seguí con el reporte.';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _errorFoto =
          'Esta opción de foto no está disponible. Podés seguir con el reporte.');
    } finally {
      if (mounted) setState(() => _eligiendoFoto = false);
    }
  }

  Future<String> _leerTexto(XFile foto) async {
    final texto = await OcrService.leer(foto.path)
        .timeout(const Duration(seconds: 10), onTimeout: () => '');
    if (mounted && identical(_foto, foto)) {
      setState(() {
        _textoOcr = texto;
        _leyendoTexto = false;
      });
    }
    return texto;
  }

  Future<void> _autocompletar() async {
    final foto = _foto;
    if (foto == null || !IaService.disponible || _cargandoIa) return;
    setState(() {
      _iaIntentada = true;
      _cargandoIa = true;
      _estadoIa = null;
    });
    try {
      final texto = await _lecturaOcr ?? '';
      if (!mounted || !identical(_foto, foto) || _guardando) return;
      final datos = await IaService.describirFoto(foto, textoOcr: texto);
      if (!mounted || !identical(_foto, foto) || _guardando) return;
      setState(() {
        if (_titulo.text.trim().isEmpty) _titulo.text = datos['titulo'] ?? '';
        if (_desc.text.trim().isEmpty) _desc.text = datos['descripcion'] ?? '';
        _categoria ??= categoriaValida(datos['categoria']);
        _estadoIa =
            'Revisá los datos. Gemini solo sugirió valores en los campos vacíos.';
      });
    } catch (_) {
      if (!mounted || !identical(_foto, foto)) return;
      setState(() => _estadoIa =
          'Gemini no pudo analizar la foto. Completá los datos a mano o volvé a intentar.');
    } finally {
      if (mounted && identical(_foto, foto)) {
        setState(() => _cargandoIa = false);
      }
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    setState(() {
      _guardando = true;
      _errorGuardado = null;
    });

    try {
      _rutaGuardada ??= await StorageService.guardarFoto(_foto);
    } catch (_) {
      if (mounted) {
        setState(() {
          _guardando = false;
          _errorGuardado =
              'No se pudo guardar la foto. Reintentá o volvé al paso 1 para cambiarla o quitarla.';
        });
      }
      return;
    }
    final texto = await _lecturaOcr ?? '';
    final autor = await NubeService.idAutor();
    if (!mounted) return;
    final item = Item(
      autorId: autor,
      id: _id,
      titulo: _titulo.text.trim(),
      descripcion: _desc.text.trim(),
      lugar: _lugar.text.trim(),
      encontrado: _encontrado!,
      fotoPath: _rutaGuardada,
      textoOcr: texto,
      categoria: _categoria ?? 'Otros',
      pregunta: _encontrado! ? _pregunta.text.trim() : null,
      respuesta: _encontrado! ? _respuesta.text.trim() : null,
    );
    final guardado = await widget.onGuardar(item);
    if (!mounted) return;
    if (guardado) {
      Navigator.pop(context, item);
      return;
    }
    setState(() {
      _guardando = false;
      _errorGuardado =
          'No se pudo guardar el reporte. Tus datos siguen aquí. Volvé a intentar.';
    });
  }

  void _ir(int paso) {
    FocusScope.of(context).unfocus();
    setState(() {
      _paso = paso;
      _mostrarError = false;
      _errorGuardado = null;
    });
    if (paso == 1 && !_iaIntentada && _titulo.text.trim().isEmpty) {
      _autocompletar();
    }
  }

  void _siguiente() {
    if (_paso == 0 && _encontrado == null) {
      setState(() => _mostrarError = true);
      return;
    }
    if (_paso == 1 && _titulo.text.trim().isEmpty) {
      setState(() => _mostrarError = true);
      _focoTitulo.requestFocus();
      return;
    }
    if (_paso < 2) {
      _ir(_paso + 1);
    } else {
      if (_encontrado! && _sinPregunta != _sinRespuesta) {
        setState(() => _mostrarError = true);
        (_sinPregunta ? _focoPregunta : _focoRespuesta).requestFocus();
        return;
      }
      FocusScope.of(context).unfocus();
      _guardar();
    }
  }

  Widget _mensaje(String texto, {bool error = false}) {
    final colores = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Text(texto,
          style: TextStyle(
              color: error ? colores.error : colores.onSurfaceVariant)),
    );
  }

  Widget _pasoTipo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Elegí el tipo de reporte para continuar.'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final encontrado in [false, true])
              ChoiceChip(
                avatar: Icon(
                  encontrado ? Icons.inventory_2_outlined : Icons.search,
                  size: 18,
                  color: _encontrado == encontrado ? textoSobreDorado : null,
                ),
                label: Text(encontrado ? 'Lo encontré' : 'Lo perdí'),
                selected: _encontrado == encontrado,
                selectedColor: ucbDorado,
                checkmarkColor: textoSobreDorado,
                labelStyle: TextStyle(
                  color: _encontrado == encontrado ? textoSobreDorado : null,
                ),
                onSelected: (_) => setState(() {
                  _encontrado = encontrado;
                  _mostrarError = false;
                }),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Tarjeta(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Foto (opcional)',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_foto != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Foto(
                      path: _foto!.path, height: 180, width: double.infinity),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    onPressed: _eligiendoFoto
                        ? null
                        : () => _tomarFoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Tomar foto'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _eligiendoFoto
                        ? null
                        : () => _tomarFoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Elegir foto'),
                  ),
                  if (_foto != null)
                    TextButton(
                      onPressed: _eligiendoFoto
                          ? null
                          : () => setState(() {
                                _foto = null;
                                _rutaGuardada = null;
                                _lecturaOcr = null;
                                _textoOcr = '';
                                _leyendoTexto = false;
                                _cargandoIa = false;
                                _errorFoto = null;
                              }),
                      child: const Text('Quitar foto'),
                    ),
                ],
              ),
              if (_errorFoto != null) _mensaje(_errorFoto!, error: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pasoDatos() {
    final ofrecerIa = _foto != null && IaService.disponible;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
            'Escribí qué objeto es para continuar. La descripción y la categoría son opcionales.'),
        const SizedBox(height: 12),
        TextField(
          controller: _titulo,
          focusNode: _focoTitulo,
          onChanged: (_) {
            if (_mostrarError) setState(() => _mostrarError = false);
          },
          decoration: InputDecoration(
            labelText: 'Nombre del objeto',
            errorText: _mostrarError ? 'Escribí el nombre del objeto.' : null,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _desc,
          maxLines: 3,
          decoration:
              const InputDecoration(labelText: 'Descripción (opcional)'),
        ),
        const SizedBox(height: 12),
        if (_cargandoIa) ...[
          const LinearProgressIndicator(
              semanticsLabel: 'Gemini está analizando la foto'),
          const SizedBox(height: 6),
          _mensaje(
              'Gemini está analizando la foto. Podés completar los campos mientras esperás.'),
        ] else if (_estadoIa != null && ofrecerIa)
          _mensaje(_estadoIa!)
        else if (!IaService.disponible)
          _mensaje('Gemini está desactivado. Completá los datos a mano.')
        else if (_foto == null)
          _mensaje('Completá los datos a mano. Podés publicar sin foto.'),
        if (ofrecerIa)
          TextButton.icon(
            onPressed: _cargandoIa ? null : _autocompletar,
            icon: const Icon(Icons.auto_awesome),
            label: Text(_iaIntentada
                ? 'Volver a intentar con Gemini'
                : 'Sugerir datos con Gemini'),
          ),
        const SizedBox(height: 12),
        const Text('Categoría', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final categoria in categorias)
              ChoiceChip(
                label: Text(categoria),
                selected: (_categoria ?? 'Otros') == categoria,
                selectedColor: ucbDorado,
                checkmarkColor: textoSobreDorado,
                labelStyle: TextStyle(
                  color: (_categoria ?? 'Otros') == categoria
                      ? textoSobreDorado
                      : null,
                ),
                onSelected: (_) => setState(() => _categoria = categoria),
              ),
          ],
        ),
        if (_leyendoTexto) ...[
          const SizedBox(height: 8),
          _mensaje('Leyendo texto de la foto…'),
        ],
        if (_textoOcr.isNotEmpty)
          Tarjeta(
            margin: const EdgeInsets.only(top: 10),
            child: Text('Texto detectado en la foto\n$_textoOcr'),
          ),
      ],
    );
  }

  Widget _pasoLugar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_encontrado!
            ? 'Agregá dónde lo encontraste o dónde lo dejaste. También podés publicar sin indicar el lugar.'
            : 'Agregá dónde lo viste por última vez. También podés publicar sin indicar el lugar.'),
        const SizedBox(height: 12),
        TextField(
          controller: _lugar,
          readOnly: _guardando,
          decoration: const InputDecoration(
            labelText: 'Lugar (opcional)',
            hintText: 'Ej. Biblioteca o bloque A',
          ),
        ),
        if (_encontrado!) ...[
          const SizedBox(height: 20),
          const Text('Verificación de quien reclama (opcional)',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text(
              'Si querés verificar a quien reclame el objeto, escribí una pregunta y su respuesta.'),
          const SizedBox(height: 10),
          TextField(
            controller: _pregunta,
            focusNode: _focoPregunta,
            readOnly: _guardando,
            onChanged: (_) {
              if (_mostrarError) setState(() {});
            },
            decoration: InputDecoration(
              labelText: 'Pregunta de verificación',
              errorText: _mostrarError && _sinPregunta && !_sinRespuesta
                  ? 'Escribí la pregunta o borrá la respuesta.'
                  : null,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _respuesta,
            focusNode: _focoRespuesta,
            readOnly: _guardando,
            onChanged: (_) {
              if (_mostrarError) setState(() {});
            },
            decoration: InputDecoration(
              labelText: 'Respuesta correcta',
              errorText: _mostrarError && _sinRespuesta && !_sinPregunta
                  ? 'Escribí la respuesta o borrá la pregunta.'
                  : null,
              errorMaxLines: 3,
            ),
          ),
        ],
      ],
    );
  }

  Widget _encabezadoPaso() {
    const titulos = [
      'Tipo de reporte',
      'Datos del objeto',
      'Lugar y publicación',
    ];
    const iconos = [
      Icons.inventory_2_outlined,
      Icons.edit_note,
      Icons.place_outlined,
    ];
    final tema = Theme.of(context);
    return Tarjeta(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconoDestacado(iconos[_paso]),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Paso ${_paso + 1} de ${titulos.length}',
                        style: tema.textTheme.labelLarge
                            ?.copyWith(color: tema.colorScheme.primary)),
                    Semantics(
                      header: true,
                      child: Text(titulos[_paso],
                          style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          )),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var paso = 0; paso < titulos.length; paso++) ...[
                  if (paso > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      height: 5,
                      decoration: BoxDecoration(
                        color: paso <= _paso
                            ? ucbDorado
                            : tema.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _paso == 0 && !_guardando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _paso > 0 && !_guardando) _ir(_paso - 1);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Nueva publicación')),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: anchoContenido),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(_paso),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _encabezadoPaso(),
                          switch (_paso) {
                            0 => _pasoTipo(),
                            1 => _pasoDatos(),
                            _ => _pasoLugar(),
                          },
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    decoration: BoxDecoration(
                      color: colorTarjeta(context),
                      border: Border(
                        top: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        if (_paso == 0 && _mostrarError)
                          _mensaje('Elegí «Lo perdí» o «Lo encontré».',
                              error: true),
                        if (_errorGuardado != null)
                          _mensaje(_errorGuardado!, error: true),
                        OverflowBar(
                          spacing: 8,
                          overflowSpacing: 4,
                          alignment: MainAxisAlignment.end,
                          children: [
                            if (_paso > 0)
                              OutlinedButton(
                                onPressed:
                                    _guardando ? null : () => _ir(_paso - 1),
                                child: const Text('Atrás'),
                              ),
                            FilledButton(
                              onPressed: _guardando || _eligiendoFoto
                                  ? null
                                  : _siguiente,
                              child: Text(switch (_paso) {
                                0 => 'Continuar a datos',
                                1 => 'Continuar a lugar',
                                _ when _guardando => 'Guardando…',
                                _ when _errorGuardado != null =>
                                  'Reintentar publicación',
                                _ => 'Publicar reporte',
                              }),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
