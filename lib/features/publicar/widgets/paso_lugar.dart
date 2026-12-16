import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/features/perfil/widgets/mis_datos.dart';

class PasoLugar extends ConsumerWidget {
  final Borrador b;
  final TextEditingController lugar;
  final TextEditingController pregunta;
  final TextEditingController respuesta;
  final FocusNode focoPregunta;
  final FocusNode focoRespuesta;

  const PasoLugar(
    this.b, {
    super.key,
    required this.lugar,
    required this.pregunta,
    required this.respuesta,
    required this.focoPregunta,
    required this.focoRespuesta,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          b.encontrado!
              ? 'Agregá dónde lo encontraste o dónde lo dejaste. También podés publicar sin indicar el lugar.'
              : 'Agregá dónde lo viste por última vez. También podés publicar sin indicar el lugar.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: lugar,
          onChanged: (valor) =>
              ref.read(publicacionProvider.notifier).editar(lugar: valor),
          readOnly: b.guardando,
          decoration: const InputDecoration(
            labelText: 'Lugar (opcional)',
            hintText: 'Ej. Biblioteca o bloque A',
          ),
        ),
        if (b.encontrado!) ...[
          const SizedBox(height: 20),
          const Text(
            'Verificación de quien reclama (opcional)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Si querés verificar a quien reclame el objeto, escribí una pregunta y su respuesta.',
          ),
          const SizedBox(height: 10),
          TextField(
            controller: pregunta,
            focusNode: focoPregunta,
            readOnly: b.guardando,
            onChanged: (valor) =>
                ref.read(publicacionProvider.notifier).editar(pregunta: valor),
            decoration: InputDecoration(
              labelText: 'Pregunta de verificación',
              errorText: b.mostrarError && b.error == ErrorCampo.pregunta
                  ? 'Escribí la pregunta o borrá la respuesta.'
                  : null,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: respuesta,
            focusNode: focoRespuesta,
            readOnly: b.guardando,
            onChanged: (valor) =>
                ref.read(publicacionProvider.notifier).editar(respuesta: valor),
            decoration: InputDecoration(
              labelText: 'Respuesta correcta',
              errorText: b.mostrarError && b.error == ErrorCampo.respuesta
                  ? 'Escribí la respuesta o borrá la pregunta.'
                  : null,
              errorMaxLines: 3,
            ),
          ),
        ],
        const SizedBox(height: 16),
        const MisDatos(),
      ],
    );
  }
}
