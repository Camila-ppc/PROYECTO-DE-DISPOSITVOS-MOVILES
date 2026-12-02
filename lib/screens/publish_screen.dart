import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/puntos.dart';
import '../services/ia_service.dart';
import '../services/ocr_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/foto.dart';
import '../widgets/tarjeta.dart';
import 'scan_screen.dart';

/// Publicar en 3 pasos: 1) tipo y foto, 2) la IA reconoce, 3) lugar y verificación.
class PublishScreen extends StatefulWidget {
  const PublishScreen({super.key});

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _pc = PageController();
  int _paso = 0;

  final _titulo = TextEditingController();
  final _desc = TextEditingController();
  final _lugar = TextEditingController();
  final _pregunta = TextEditingController();
  final _respuesta = TextEditingController();
  bool _encontrado = false;
  XFile? _foto;
  bool _cargandoIa = false;
  bool _leyendoTexto = false;
  bool _guardando = false;
  bool _iaHecha = false;
  String _categoria = 'Otros';
  String _textoOcr = '';

  @override
  void dispose() {
    _pc.dispose();
    _titulo.dispose();
    _desc.dispose();
    _lugar.dispose();
    _pregunta.dispose();
    _respuesta.dispose();
    super.dispose();
  }

  // ---------- lógica (la tuya) ----------

  Future<void> _tomarFoto(ImageSource fuente) async {
    final f = await ImagePicker().pickImage(
      source: fuente,
      imageQuality: 70,
      maxWidth: 1280, // más liviana: sube rápido y cuesta menos en la IA
      maxHeight: 1280,
    );
    if (f == null || !mounted) return;
    setState(() {
      _foto = f;
      _textoOcr = '';
      _iaHecha = false;
    });
    _leerTexto(f);
  }

  /// OCR local (ML Kit): corre solo al elegir la foto, sin internet.
  Future<void> _leerTexto(XFile foto) async {
    if (!OcrService.disponible) return;
    setState(() => _leyendoTexto = true);
    final texto = await OcrService.leer(foto.path);
    if (!mounted || _foto?.path != foto.path) return; // cambió la foto
    setState(() {
      _textoOcr = texto;
      _leyendoTexto = false;
    });
  }

  void _aviso(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _autocompletar() async {
    final foto = _foto;
    if (foto == null) return;
    setState(() => _cargandoIa = true);
    try {
      // Si el OCR todavía está leyendo, esperamos para mandarlo junto.
      while (_leyendoTexto && mounted) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
      if (!mounted) return;
      final r = await IaService.describirFoto(foto, textoOcr: _textoOcr);
      if (!mounted) return;
      setState(() {
        _titulo.text = r['titulo'] ?? '';
        _desc.text = r['descripcion'] ?? '';
        _categoria = categoriaValida(r['categoria']);
        _iaHecha = true;
      });
    } on IaException catch (e) {
      _aviso(e.mensaje);
    } finally {
      if (mounted) setState(() => _cargandoIa = false);
    }
  }

  Future<void> _escanearPunto() async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
    if (codigo == null || !mounted) return;
    if (codigo.startsWith(qrPrefijoPunto)) {
      setState(() => _lugar.text = codigo.substring(qrPrefijoPunto.length));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ese QR no es de un punto de entrega')));
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (_titulo.text.trim().isEmpty) {
      _aviso('Escribe qué es el objeto (o usa el botón IA).');
      return;
    }
    setState(() => _guardando = true);
    final ruta = await StorageService.guardarFoto(_foto);
    if (!mounted) return;
    Navigator.pop(
      context,
      Item(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        titulo: _titulo.text.trim(),
        descripcion: _desc.text.trim(),
        lugar: _lugar.text.trim(),
        encontrado: _encontrado,
        fotoPath: ruta,
        textoOcr: _textoOcr,
        categoria: _categoria,
        pregunta: _encontrado ? _pregunta.text.trim() : null,
        respuesta: _encontrado ? _respuesta.text.trim() : null,
      ),
    );
  }

  // ---------- pasos ----------

  void _ir(int paso) {
    setState(() => _paso = paso);
    _pc.animateToPage(paso,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic);
    // Al llegar al paso de la IA, analiza la foto sola.
    if (paso == 1 &&
        _foto != null &&
        !_iaHecha &&
        _titulo.text.isEmpty &&
        IaService.disponible) {
      _autocompletar();
    }
  }

  void _siguiente() {
    if (_paso == 1 && _titulo.text.trim().isEmpty) {
      _aviso('Escribe qué es el objeto (o usa el botón IA).');
      return;
    }
    if (_paso < 2) {
      _ir(_paso + 1);
    } else {
      _guardar();
    }
  }

  // ---------- diseño ----------

  Widget _indicador() {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i <= _paso ? ucbDorado : cs.onSurface.withAlpha(30),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
        ],
      ),
    );
  }

  TextStyle? get _tituloPaso => Theme.of(context)
      .textTheme
      .headlineSmall
      ?.copyWith(fontWeight: FontWeight.bold);

  Widget _tarjetaOcr() {
    if (_leyendoTexto) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(semanticsLabel: 'Leyendo texto'),
      );
    }
    if (_textoOcr.isEmpty) return const SizedBox.shrink();
    return Tarjeta(
      margin: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(Icons.text_fields, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Texto detectado: $_textoOcr',
                maxLines: 4, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _paso1() {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Qué pasó?', style: _tituloPaso),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: false, label: Text('Lo perdí')),
                ButtonSegment(value: true, label: Text('Lo encontré')),
              ],
              selected: {_encontrado},
              onSelectionChanged: (s) => setState(() => _encontrado = s.first),
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _foto == null
                ? Container(
                    key: const ValueKey('vacio'),
                    height: 220,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cs.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cs.primary.withAlpha(90)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined,
                            size: 48, color: cs.primary),
                        const SizedBox(height: 8),
                        const Text('Sacale una foto al objeto'),
                      ],
                    ),
                  )
                : ClipRRect(
                    key: ValueKey(_foto!.path),
                    borderRadius: BorderRadius.circular(20),
                    child: Foto(
                        path: _foto!.path,
                        height: 220,
                        width: double.infinity),
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _tomarFoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Cámara'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _tomarFoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo),
                  label: const Text('Galería'),
                ),
              ),
            ],
          ),
          _tarjetaOcr(),
        ],
      ),
    );
  }

  Widget _paso2() {
    final cs = Theme.of(context).colorScheme;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _cargandoIa
          ? Center(
              key: const ValueKey('cargando'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Icon(Icons.auto_awesome, color: cs.primary),
                  const SizedBox(height: 6),
                  const Text('La IA está mirando tu foto…'),
                ],
              ),
            )
          : SingleChildScrollView(
              key: const ValueKey('form'),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Confirmá los datos', style: _tituloPaso),
                  const SizedBox(height: 4),
                  Text(
                    _foto == null
                        ? 'No hay foto: completá los datos a mano.'
                        : (IaService.disponible
                            ? 'La IA propone esto, corregilo si hace falta.'
                            : 'La IA no está configurada: completá a mano.'),
                    style: TextStyle(color: cs.onSurface.withAlpha(170)),
                  ),
                  const SizedBox(height: 16),
                  const Text('Categoría',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in categorias)
                        ChoiceChip(
                          label: Text(c),
                          avatar: Icon(iconoCategoria(c),
                              size: 18,
                              color:
                                  _categoria == c ? textoSobreDorado : null),
                          selected: _categoria == c,
                          showCheckmark: false,
                          selectedColor: ucbDorado,
                          labelStyle: TextStyle(
                              color:
                                  _categoria == c ? textoSobreDorado : null),
                          onSelected: (_) => setState(() => _categoria = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _titulo,
                    decoration: const InputDecoration(labelText: 'Qué es'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _desc,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                  if (_foto != null) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _autocompletar,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Analizar con IA'),
                    ),
                  ],
                  _tarjetaOcr(),
                ],
              ),
            ),
    );
  }

  Widget _paso3() {
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Dónde?', style: _tituloPaso),
          const SizedBox(height: 14),
          TextField(
            controller: _lugar,
            decoration: InputDecoration(
              labelText: 'Dónde (bloque, aula...)',
              suffixIcon: IconButton(
                tooltip: 'Escanear QR del punto',
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: _escanearPunto,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in puntosEntrega)
                ActionChip(
                  label: Text(p),
                  onPressed: () => setState(() => _lugar.text = p),
                ),
            ],
          ),
          if (_encontrado) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(Icons.verified_user, color: cs.primary, size: 20),
                const SizedBox(width: 8),
                const Text('Verificación del dueño (opcional)',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Dejá una pregunta que solo el verdadero dueño sepa responder.',
              style:
                  TextStyle(fontSize: 12, color: cs.onSurface.withAlpha(150)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pregunta,
              decoration: const InputDecoration(
                  labelText: 'Pregunta que solo el dueño sabría'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _respuesta,
              decoration:
                  const InputDecoration(labelText: 'Respuesta correcta'),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ocupado = _guardando || _cargandoIa;
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva publicación')),
      body: Column(
        children: [
          _indicador(),
          Expanded(
            child: PageView(
              controller: _pc,
              physics: const NeverScrollableScrollPhysics(),
              children: [_paso1(), _paso2(), _paso3()],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                children: [
                  if (_paso > 0) ...[
                    OutlinedButton(
                      onPressed: ocupado ? null : () => _ir(_paso - 1),
                      child: const Text('Atrás'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: ocupado ? null : _siguiente,
                      child: Text(_paso == 2
                          ? (_guardando ? 'Publicando…' : 'Publicar')
                          : 'Siguiente'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
