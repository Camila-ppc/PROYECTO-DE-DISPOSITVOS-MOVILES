import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/categorias.dart';
import '../providers/publicacion_provider.dart';
import '../providers/servicios_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/foto.dart';
import '../widgets/icono_destacado.dart';
import '../widgets/tarjeta.dart';

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _titulo = TextEditingController();
  final _desc = TextEditingController();
  final _lugar = TextEditingController();
  final _pregunta = TextEditingController();
  final _respuesta = TextEditingController();
  final _focoTitulo = FocusNode();
  final _focoPregunta = FocusNode();
  final _focoRespuesta = FocusNode();
  Publicacion get _control => ref.read(publicacionProvider.notifier);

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

  void _atras() {
    FocusScope.of(context).unfocus();
    _control.atras();
  }

  Future<void> _siguiente() async {
    FocusScope.of(context).unfocus();
    final id = await _control.siguiente();
    if (!mounted) return;
    if (id != null) {
      Navigator.pop(context, id);
      return;
    }
    final actual = ref.read(publicacionProvider);
    if (!actual.mostrarError) return;
    switch (actual.error) {
      case ErrorCampo.titulo:
        _focoTitulo.requestFocus();
      case ErrorCampo.pregunta:
        _focoPregunta.requestFocus();
      case ErrorCampo.respuesta:
        _focoRespuesta.requestFocus();
      default:
        break;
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

  Widget _pasoTipo(Borrador b) {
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
                onSelected: (_) => _control.editar(encontrado: encontrado),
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
              if (foto != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Foto(
                      path: foto.path, height: 180, width: double.infinity),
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
                        : () => _control.tomarFoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Tomar foto'),
                  ),
                  OutlinedButton.icon(
                    onPressed: ocr.eligiendo
                        ? null
                        : () => _control.tomarFoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Elegir foto'),
                  ),
                  if (foto != null)
                    TextButton(
                      onPressed: ocr.eligiendo ? null : _control.quitarFoto,
                      child: const Text('Quitar foto'),
                    ),
                ],
              ),
              if (ocr.mensaje != null) _mensaje(ocr.mensaje!, error: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pasoDatos(Borrador b) {
    final ocr = ref.watch(fotoPublicacionProvider);
    final foto = ocr.foto;
    final activa = ref.watch(iaActivaProvider);
    final nombre = ref.watch(nombreIaProvider);
    final ofrecerIa = foto != null && activa;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
            'Escribí qué objeto es para continuar. La descripción y la categoría son opcionales.'),
        const SizedBox(height: 12),
        TextField(
          controller: _titulo,
          focusNode: _focoTitulo,
          onChanged: (valor) => _control.editar(titulo: valor),
          decoration: InputDecoration(
            labelText: 'Nombre del objeto',
            errorText: b.mostrarError ? 'Escribí el nombre del objeto.' : null,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _desc,
          onChanged: (valor) => _control.editar(descripcion: valor),
          maxLines: 3,
          decoration:
              const InputDecoration(labelText: 'Descripción (opcional)'),
        ),
        const SizedBox(height: 12),
        if (b.cargandoIa) ...[
          LinearProgressIndicator(
              semanticsLabel: '$nombre está analizando la foto'),
          const SizedBox(height: 6),
          _mensaje(
              '$nombre está analizando la foto. Podés completar los campos mientras esperás.'),
        ] else if (b.estadoIa != null && ofrecerIa)
          _mensaje(b.estadoIa!)
        else if (!activa)
          _mensaje('$nombre está desactivado. Completá los datos a mano.')
        else if (foto == null)
          _mensaje('Completá los datos a mano. Podés publicar sin foto.'),
        if (ofrecerIa)
          TextButton.icon(
            onPressed: b.cargandoIa ? null : _control.autocompletar,
            icon: const Icon(Icons.auto_awesome),
            label: Text(b.iaIntentada
                ? 'Volver a intentar con $nombre'
                : 'Sugerir datos con $nombre'),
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
                onSelected: (_) => _control.editar(categoria: categoria),
              ),
          ],
        ),
        if (ocr.leyendo) ...[
          const SizedBox(height: 8),
          _mensaje('Leyendo texto de la foto…'),
        ],
        if (ocr.texto.isNotEmpty)
          Tarjeta(
            margin: const EdgeInsets.only(top: 10),
            child: Text('Texto detectado en la foto\n${ocr.texto}'),
          ),
      ],
    );
  }

  Widget _pasoLugar(Borrador b) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(b.encontrado!
            ? 'Agregá dónde lo encontraste o dónde lo dejaste. También podés publicar sin indicar el lugar.'
            : 'Agregá dónde lo viste por última vez. También podés publicar sin indicar el lugar.'),
        const SizedBox(height: 12),
        TextField(
          controller: _lugar,
          onChanged: (valor) => _control.editar(lugar: valor),
          readOnly: b.guardando,
          decoration: const InputDecoration(
            labelText: 'Lugar (opcional)',
            hintText: 'Ej. Biblioteca o bloque A',
          ),
        ),
        if (b.encontrado!) ...[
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
            readOnly: b.guardando,
            onChanged: (valor) => _control.editar(pregunta: valor),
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
            controller: _respuesta,
            focusNode: _focoRespuesta,
            readOnly: b.guardando,
            onChanged: (valor) => _control.editar(respuesta: valor),
            decoration: InputDecoration(
              labelText: 'Respuesta correcta',
              errorText: b.mostrarError && b.error == ErrorCampo.respuesta
                  ? 'Escribí la respuesta o borrá la pregunta.'
                  : null,
              errorMaxLines: 3,
            ),
          ),
        ],
      ],
    );
  }

  Widget _encabezadoPaso(Borrador b) {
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
              IconoDestacado(iconos[b.paso]),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Paso ${b.paso + 1} de ${titulos.length}',
                        style: tema.textTheme.labelLarge
                            ?.copyWith(color: tema.colorScheme.primary)),
                    Semantics(
                      header: true,
                      child: Text(titulos[b.paso],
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
                        color: paso <= b.paso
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
    final b = ref.watch(publicacionProvider);
    final ocr = ref.watch(fotoPublicacionProvider);
    ref.listen(publicacionProvider.select((d) => (d.titulo, d.descripcion)),
        (_, campos) {
      // Al escribir a mano se conserva la selección y la composición del teclado.
      if (_titulo.text != campos.$1) _titulo.text = campos.$1;
      if (_desc.text != campos.$2) _desc.text = campos.$2;
    });
    return PopScope(
      canPop: b.paso == 0 && !b.guardando,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && b.paso > 0 && !b.guardando) _atras();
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
                      key: ValueKey(b.paso),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _encabezadoPaso(b),
                          switch (b.paso) {
                            0 => _pasoTipo(b),
                            1 => _pasoDatos(b),
                            _ => _pasoLugar(b),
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
                        if (b.paso == 0 && b.mostrarError)
                          _mensaje('Elegí «Lo perdí» o «Lo encontré».',
                              error: true),
                        if (b.errorGuardado != null)
                          _mensaje(b.errorGuardado!, error: true),
                        OverflowBar(
                          spacing: 8,
                          overflowSpacing: 4,
                          alignment: MainAxisAlignment.end,
                          children: [
                            if (b.paso > 0)
                              OutlinedButton(
                                onPressed: b.guardando ? null : _atras,
                                child: const Text('Atrás'),
                              ),
                            FilledButton(
                              onPressed: b.guardando || ocr.eligiendo
                                  ? null
                                  : _siguiente,
                              child: Text(switch (b.paso) {
                                0 => 'Continuar a datos',
                                1 => 'Continuar a lugar',
                                _ when b.guardando => 'Guardando…',
                                _ when b.errorGuardado != null =>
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
