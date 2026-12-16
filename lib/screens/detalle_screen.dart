import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/categorias.dart';
import '../models/item.dart';
import '../models/tiempo.dart';
import '../providers/reportes_provider.dart';
import '../providers/coincidencias_provider.dart';
import '../widgets/animados.dart';
import '../widgets/estado_chip.dart';
import '../widgets/item_imagen.dart';
import '../widgets/pista_coincidencia.dart';
import '../widgets/tarjeta.dart';

class DetalleScreen extends ConsumerWidget {
  final String itemId;
  const DetalleScreen({super.key, required this.itemId});

  Future<void> _reclamar(BuildContext context, WidgetRef ref, Item it) async {
    var texto = '';
    final tienePregunta = it.pregunta != null && it.pregunta!.isNotEmpty;

    final respuesta = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Verificar que es tuyo'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tienePregunta
                ? it.pregunta!
                : 'Este objeto no tiene pregunta de verificación.'),
            if (tienePregunta) ...[
              const SizedBox(height: 12),
              TextField(
                onChanged: (valor) => texto = valor,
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
            onPressed: () => Navigator.pop(context, texto),
            child: const Text('Verificar'),
          ),
        ],
      ),
    );
    if (respuesta == null || !context.mounted) return;
    final resultado =
        await ref.read(reclamoProvider(itemId).notifier).verificar(respuesta);
    if (!context.mounted) return;
    final mensaje = switch (resultado) {
      ResultadoReclamo.verificado => '✅ Verificado, objeto reclamado',
      ResultadoReclamo.incorrecto => '❌ Respuesta incorrecta',
      ResultadoReclamo.fallo => 'No se pudo guardar el reclamo. Reintenta.',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Widget _coincidencias(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final filas = <Widget>[];
    var n = 0;
    for (final c in ref.watch(relacionadasProvider(itemId))) {
      final otro = ref.watch(reporteProvider(c.itemId));
      if (otro == null) continue;
      filas.add(Entrada(
        indice: n++,
        child: Tarjeta(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ReporteComparado(item: otro),
              const SizedBox(height: 8),
              PistaCoincidencia(coincidencia: c),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  rutaSuave(DetalleScreen(itemId: otro.id)),
                ),
                child: const Text('Abrir reporte'),
              ),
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
            Expanded(
              child: Text('Posibles coincidencias',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...filas,
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final it = ref.watch(reporteProvider(itemId));
    if (it == null) return Scaffold(appBar: AppBar());
    final verificando = ref.watch(reclamoProvider(itemId));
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
                  onPressed:
                      verificando ? null : () => _reclamar(context, ref, it),
                  icon: verificando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.verified_user),
                  label:
                      Text(verificando ? 'Verificando…' : 'Es mío, reclamar'),
                ),
              ),
            ),
          ],
          _coincidencias(context, ref),
        ],
      ),
    );
  }
}
