import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/features/publicar/widgets/mensaje_estado.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/models/categorias.dart';
import 'package:ucb_perdidos/providers/servicios_provider.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class PasoDatos extends ConsumerWidget {
  final Borrador b;
  final TextEditingController titulo;
  final TextEditingController descripcion;
  final FocusNode focoTitulo;

  const PasoDatos(
    this.b, {
    super.key,
    required this.titulo,
    required this.descripcion,
    required this.focoTitulo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ocr = ref.watch(fotoPublicacionProvider);
    final foto = ocr.foto;
    final activa = ref.watch(iaActivaProvider);
    final nombre = ref.watch(nombreIaProvider);
    final ofrecerIa = foto != null && activa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Escribí qué objeto es para continuar. La descripción y la categoría son opcionales.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: titulo,
          focusNode: focoTitulo,
          onChanged: (valor) =>
              ref.read(publicacionProvider.notifier).editar(titulo: valor),
          decoration: InputDecoration(
            labelText: 'Nombre del objeto',
            errorText: b.mostrarError ? 'Escribí el nombre del objeto.' : null,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: descripcion,
          onChanged: (valor) =>
              ref.read(publicacionProvider.notifier).editar(descripcion: valor),
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Descripción (opcional)',
          ),
        ),
        const SizedBox(height: 12),
        if (b.cargandoIa) ...[
          LinearProgressIndicator(
            semanticsLabel: '$nombre está analizando la foto',
          ),
          const SizedBox(height: 6),
          MensajeEstado(
            '$nombre está analizando la foto. Podés completar los campos mientras esperás.',
          ),
        ] else if (b.estadoIa != null && ofrecerIa)
          MensajeEstado(b.estadoIa!)
        else if (!activa)
          MensajeEstado('$nombre está desactivado. Completá los datos a mano.')
        else if (foto == null)
          MensajeEstado('Completá los datos a mano. Podés publicar sin foto.'),
        if (ofrecerIa)
          TextButton.icon(
            onPressed: b.cargandoIa
                ? null
                : ref.read(publicacionProvider.notifier).autocompletar,
            icon: const Icon(Icons.auto_awesome),
            label: Text(
              b.iaIntentada
                  ? 'Volver a intentar con $nombre'
                  : 'Sugerir datos con $nombre',
            ),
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
                selected: (b.categoria ?? 'Otros') == categoria,
                selectedColor: ucbDorado,
                checkmarkColor: textoSobreDorado,
                labelStyle: TextStyle(
                  color: (b.categoria ?? 'Otros') == categoria
                      ? textoSobreDorado
                      : null,
                ),
                onSelected: (_) => ref
                    .read(publicacionProvider.notifier)
                    .editar(categoria: categoria),
              ),
          ],
        ),
        if (ocr.leyendo) ...[
          const SizedBox(height: 8),
          MensajeEstado('Leyendo texto de la foto…'),
        ],
        if (ocr.texto.isNotEmpty)
          Tarjeta(
            margin: const EdgeInsets.only(top: 10),
            child: Text('Texto detectado en la foto\n${ocr.texto}'),
          ),
      ],
    );
  }
}
