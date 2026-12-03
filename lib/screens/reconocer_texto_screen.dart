import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_theme.dart';
import '../widgets/icono_destacado.dart';
import '../widgets/tarjeta.dart';

class ReconocerTextoScreen extends StatefulWidget {
  const ReconocerTextoScreen({super.key});

  @override
  State<ReconocerTextoScreen> createState() => _ReconocerTextoScreenState();
}

class _ReconocerTextoScreenState extends State<ReconocerTextoScreen> {
  // Este canal conecta la pantalla con ML Kit en MainActivity.kt.
  static const _canalOcr = MethodChannel('ucb_perdidos/ocr');
  final _selector = ImagePicker();
  XFile? _foto;
  bool _eligiendo = false;
  bool _leyendo = false;
  String _texto = '';
  String? _mensaje;

  bool get _ocupado => _eligiendo || _leyendo;

  Future<void> _seleccionarFoto(ImageSource origen) async {
    if (_ocupado) return;
    setState(() => _eligiendo = true);
    try {
      final foto = await _selector.pickImage(
        source: origen,
        maxWidth: 2560,
        maxHeight: 2560,
      );
      if (!mounted || foto == null) return;
      setState(() {
        _foto = foto;
        _texto = '';
        _mensaje = null;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _mensaje = error.code.startsWith('camera_access')
            ? 'No hay acceso a la cámara. Elegí una foto de la galería o habilitá la cámara en Ajustes.'
            : 'No se pudo abrir la foto. Volvé a intentar o elegí otra.';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _mensaje =
          'El selector de fotos no está disponible en este dispositivo.');
    } finally {
      if (mounted) setState(() => _eligiendo = false);
    }
  }

  Future<void> _reconocerTexto() async {
    final foto = _foto;
    if (foto == null || _ocupado) return;
    setState(() {
      _leyendo = true;
      _mensaje = null;
    });
    try {
      final resultado =
          await _canalOcr.invokeMethod<String>('reconocerTexto', foto.path);
      if (!mounted) return;
      setState(() {
        _texto = resultado?.trim() ?? '';
        if (_texto.isEmpty) {
          _mensaje =
              'No se detectó texto. Tomá o elegí una foto con buena luz y con las letras de cerca.';
        }
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() => _mensaje =
          'No se pudo leer la imagen. Volvé a intentar o elegí otra foto.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(
          () => _mensaje = 'La lectura de fotos está disponible en Android.');
    } finally {
      if (mounted) setState(() => _leyendo = false);
    }
  }

  Future<void> _copiarTexto() async {
    String mensaje;
    try {
      await Clipboard.setData(ClipboardData(text: _texto));
      mensaje = 'Texto copiado.';
    } on PlatformException {
      mensaje =
          'No se pudo copiar. Mantené presionado el texto para seleccionarlo.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    final foto = _foto;
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reconocer texto')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: anchoContenido),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Tarjeta(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          IconoDestacado(Icons.document_scanner_outlined),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                                'Tomá o elegí una foto y tocá «Leer texto de la foto».'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Tomar foto'),
                        onPressed: _ocupado
                            ? null
                            : () => _seleccionarFoto(ImageSource.camera),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Elegir foto de la galería'),
                        onPressed: _ocupado
                            ? null
                            : () => _seleccionarFoto(ImageSource.gallery),
                      ),
                      FilledButton.icon(
                        icon: const Icon(Icons.text_fields),
                        label: const Text('Leer texto de la foto'),
                        onPressed:
                            foto == null || _ocupado ? null : _reconocerTexto,
                      ),
                    ],
                  ),
                ),
                if (_leyendo) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(
                      semanticsLabel: 'Leyendo texto de la foto'),
                  const SizedBox(height: 6),
                  Semantics(
                      liveRegion: true,
                      child: const Text('Leyendo texto de la foto…')),
                ],
                if (_mensaje != null) ...[
                  const SizedBox(height: 12),
                  Semantics(liveRegion: true, child: Text(_mensaje!)),
                ],
                if (_texto.isNotEmpty)
                  Tarjeta(
                    margin: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Texto reconocido',
                            style: tema.textTheme.titleMedium),
                        TextButton.icon(
                          icon: const Icon(Icons.copy),
                          label: const Text('Copiar texto'),
                          onPressed: _ocupado ? null : _copiarTexto,
                        ),
                        SelectableText(_texto),
                      ],
                    ),
                  ),
                if (foto != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      File(foto.path),
                      height: 200,
                      fit: BoxFit.contain,
                      cacheWidth: 800,
                      semanticLabel: 'Vista previa de la foto',
                      errorBuilder: (_, __, ___) =>
                          const Text('Vista previa no disponible.'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
