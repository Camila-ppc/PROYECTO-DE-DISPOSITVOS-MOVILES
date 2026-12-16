import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/features/publicar/widgets/mensaje_estado.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/widgets/foto.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class PasoTipo extends ConsumerWidget {
  final Borrador b;

  const PasoTipo(this.b, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ocr = ref.watch(fotoPublicacionProvider);
    final foto = ocr.foto;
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
                  color: b.encontrado == encontrado ? textoSobreDorado : null,
                ),
                label: Text(encontrado ? 'Lo encontré' : 'Lo perdí'),
                selected: b.encontrado == encontrado,
                selectedColor: ucbDorado,
                checkmarkColor: textoSobreDorado,
                labelStyle: TextStyle(
                  color: b.encontrado == encontrado ? textoSobreDorado : null,
                ),
                onSelected: (_) => ref
                    .read(publicacionProvider.notifier)
                    .editar(encontrado: encontrado),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Tarjeta(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Foto (opcional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (foto != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Foto(
                    path: foto.path,
                    height: 180,
                    width: double.infinity,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    onPressed: ocr.eligiendo
                        ? null
                        : () => ref
                            .read(publicacionProvider.notifier)
                            .tomarFoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Tomar foto'),
                  ),
                  OutlinedButton.icon(
                    onPressed: ocr.eligiendo
                        ? null
                        : () => ref
                            .read(publicacionProvider.notifier)
                            .tomarFoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Elegir foto'),
                  ),
                  if (foto != null)
                    TextButton(
                      onPressed: ocr.eligiendo
                          ? null
                          : ref.read(publicacionProvider.notifier).quitarFoto,
                      child: const Text('Quitar foto'),
                    ),
                ],
              ),
              if (ocr.mensaje != null) MensajeEstado(ocr.mensaje!, error: true),
            ],
          ),
        ),
      ],
    );
  }
}
