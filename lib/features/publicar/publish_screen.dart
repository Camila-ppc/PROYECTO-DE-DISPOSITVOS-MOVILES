import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/features/publicar/widgets/encabezado_paso.dart';
import 'package:ucb_perdidos/features/publicar/widgets/mensaje_estado.dart';
import 'package:ucb_perdidos/features/publicar/widgets/paso_datos.dart';
import 'package:ucb_perdidos/features/publicar/widgets/paso_lugar.dart';
import 'package:ucb_perdidos/features/publicar/widgets/paso_tipo.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';

class PublishScreen extends ConsumerStatefulWidget {
  final bool? encontrado; // tipo ya elegido desde el inicio

  const PublishScreen({super.key, this.encontrado});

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
  void initState() {
    super.initState();
    if (widget.encontrado != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _control.editar(encontrado: widget.encontrado);
      });
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(publicacionProvider);
    final ocr = ref.watch(fotoPublicacionProvider);
    ref.listen(publicacionProvider.select((d) => (d.titulo, d.descripcion)), (
      _,
      campos,
    ) {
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
                          EncabezadoPaso(b),
                          switch (b.paso) {
                            0 => PasoTipo(b),
                            1 => PasoDatos(
                                b,
                                titulo: _titulo,
                                descripcion: _desc,
                                focoTitulo: _focoTitulo,
                              ),
                            _ => PasoLugar(
                                b,
                                lugar: _lugar,
                                pregunta: _pregunta,
                                respuesta: _respuesta,
                                focoPregunta: _focoPregunta,
                                focoRespuesta: _focoRespuesta,
                              ),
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
                          MensajeEstado(
                            'Elegí «Lo perdí» o «Lo encontré».',
                            error: true,
                          ),
                        if (b.errorGuardado != null)
                          MensajeEstado(b.errorGuardado!, error: true),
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
