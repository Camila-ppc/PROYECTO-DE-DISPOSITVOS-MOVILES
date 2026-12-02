import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/puntos.dart';
import '../models/tiempo.dart';
import '../services/verificacion_service.dart';
import '../widgets/animados.dart';
import '../widgets/estado_chip.dart';
import '../widgets/item_imagen.dart';
import '../widgets/tarjeta.dart';

class DetalleScreen extends StatefulWidget {
  final Item item;

  /// Todas las publicaciones, para mostrar las coincidencias.
  final List<Item> todos;

  const DetalleScreen({super.key, required this.item, this.todos = const []});

  @override
  State<DetalleScreen> createState() => _DetalleScreenState();
}

class _DetalleScreenState extends State<DetalleScreen> {
  bool _verificando = false;

  Item get it => widget.item;

  // ---------- lógica (la tuya, sin cambios) ----------
  Future<void> _reclamar() async {
    final ctrl = TextEditingController();
    final tienePregunta = it.pregunta != null && it.pregunta!.isNotEmpty;

    final respuesta = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Verificar que es tuyo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tienePregunta
                ? it.pregunta!
                : 'Este objeto no tiene pregunta de verificación.'),
            if (tienePregunta) ...[
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(labelText: 'Tu respuesta'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, ctrl.text),
            child: const Text('Verificar'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (respuesta == null || !mounted) return;
    setState(() => _verificando = true);
    final ok = !tienePregunta ||
        await VerificacionService.respuestaCorrecta(
          pregunta: it.pregunta!,
          esperada: it.respuesta ?? '',
          dada: respuesta,
        );
    if (!mounted) return;
    setState(() {
      _verificando = false;
      if (ok) it.reclamado = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? '✅ Verificado, objeto reclamado'
            : '❌ Respuesta incorrecta')));
  }

  // ---------- diseño ----------
  Widget _coincidencias() {
    final cs = Theme.of(context).colorScheme;
    final filas = <Widget>[];
    var n = 0;
    for (final c in it.coincidencias) {
      final otro = widget.todos.where((x) => x.id == c.itemId).firstOrNull;
      if (otro == null) continue;
      filas.add(Entrada(
        indice: n++,
        child: Tarjeta(
          onTap: () => Navigator.push(
            context,
            rutaSuave(DetalleScreen(item: otro, todos: widget.todos)),
          ),
          child: Row(
            children: [
              ItemImagen(item: otro, width: 56, height: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(otro.titulo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        Text('${c.puntaje}%',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: cs.primary)),
                      ],
                    ),
                    if (c.motivo.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(c.motivo,
                            style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurface.withAlpha(170))),
                      ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: c.puntaje / 100),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: v, minHeight: 6),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ));
    }
    if (filas.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(Icons.auto_awesome, size: 18, color: cs.primary),
            const SizedBox(width: 6),
            Text('Posibles coincidencias',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ...filas,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final f = it.fecha;
    return Scaffold(
      appBar: AppBar(title: Text(it.titulo)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Entrada(
            child: ItemImagen(
                item: it, width: double.infinity, height: 240, radius: 24),
          ),
          const SizedBox(height: 14),
          Entrada(
            indice: 1,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                EstadoChip(item: it),
                Chip(
                  avatar: Icon(iconoCategoria(it.categoria), size: 16),
                  label: Text(it.categoria),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Entrada(indice: 2, child: Text(it.descripcion)),
          if (it.textoOcr.isNotEmpty) ...[
            const SizedBox(height: 8),
            Entrada(
              indice: 2,
              child: Tarjeta(
                child: Row(
                  children: [
                    Icon(Icons.text_fields, color: cs.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Texto en la foto: ${it.textoOcr}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Entrada(
            indice: 3,
            child: Tarjeta(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(it.lugar.isEmpty ? 'Sin lugar' : it.lugar),
                    subtitle: const Text('Lugar'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: Text('${f.day}/${f.month}/${f.year}'),
                    subtitle: Text(tiempoRelativo(f)),
                  ),
                ],
              ),
            ),
          ),
          if (it.encontrado && !it.reclamado) ...[
            const SizedBox(height: 6),
            Entrada(
              indice: 4,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _verificando ? null : _reclamar,
                  icon: _verificando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.verified_user),
                  label:
                      Text(_verificando ? 'Verificando…' : 'Es mío, reclamar'),
                ),
              ),
            ),
          ],
          _coincidencias(),
          const SizedBox(height: 18),
          Entrada(
            indice: 5,
            child: Center(
              child: Column(
                children: [
                  Text('QR del objeto',
                      style: TextStyle(color: cs.onSurface.withAlpha(170))),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: QrImageView(
                      data: '$qrPrefijoObjeto${it.id}',
                      size: 150,
                      backgroundColor: Colors.white,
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
