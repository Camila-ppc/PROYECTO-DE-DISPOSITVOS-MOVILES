import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ucb_perdidos/providers/ocr_provider.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/widgets/icono_destacado.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class ReconocerTextoScreen extends ConsumerWidget {
  const ReconocerTextoScreen({super.key});

  Future<void> _copiarTexto(BuildContext context, String texto) async {
    String mensaje;
    try {
      await Clipboard.setData(ClipboardData(text: texto));
      mensaje = 'Texto copiado.';
    } on PlatformException {
      mensaje =
          'No se pudo copiar. Mantené presionado el texto para seleccionarlo.';
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = ocrProvider(FlujoOcr.independiente);
    final lectura = ref.watch(provider);
    final control = ref.read(provider.notifier);
    final foto = lectura.foto;
    final texto = lectura.texto;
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
                              'Tomá o elegí una foto y tocá «Leer texto de la foto».',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: const Text('Tomar foto'),
                        onPressed: lectura.ocupado
                            ? null
                            : () => control.seleccionar(ImageSource.camera),
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Elegir foto de la galería'),
                        onPressed: lectura.ocupado
                            ? null
                            : () => control.seleccionar(ImageSource.gallery),
                      ),
                      FilledButton.icon(
                        icon: const Icon(Icons.text_fields),
                        label: const Text('Leer texto de la foto'),
                        onPressed: foto == null || lectura.ocupado
                            ? null
                            : control.reconocer,
                      ),
                    ],
                  ),
                ),
                if (lectura.leyendo) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Leyendo texto de la foto',
                  ),
                  const SizedBox(height: 6),
                  Semantics(
                    liveRegion: true,
                    child: const Text('Leyendo texto de la foto…'),
                  ),
                ],
                if (lectura.mensaje != null) ...[
                  const SizedBox(height: 12),
                  Semantics(liveRegion: true, child: Text(lectura.mensaje!)),
                ],
                if (texto.isNotEmpty)
                  Tarjeta(
                    margin: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Texto reconocido',
                          style: tema.textTheme.titleMedium,
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.copy),
                          label: const Text('Copiar texto'),
                          onPressed: lectura.ocupado
                              ? null
                              : () => _copiarTexto(context, texto),
                        ),
                        SelectableText(texto),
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
