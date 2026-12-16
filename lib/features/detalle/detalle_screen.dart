import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/models/categorias.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/features/perfil/widgets/dialogo_datos.dart';
import 'package:ucb_perdidos/providers/perfil_provider.dart';
import 'package:ucb_perdidos/core/utils/tiempo.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';
import 'package:ucb_perdidos/providers/coincidencias_provider.dart';
import 'package:ucb_perdidos/widgets/animados.dart';
import 'package:ucb_perdidos/widgets/estado_chip.dart';
import 'package:ucb_perdidos/widgets/item_imagen.dart';
import 'package:ucb_perdidos/widgets/pista_coincidencia.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class DetalleScreen extends ConsumerWidget {
  final String itemId;
  const DetalleScreen({super.key, required this.itemId});

  Future<void> _reclamar(BuildContext context, WidgetRef ref, Item it) async {
    final perfil = await ref.read(perfilProvider.future);
    if (!context.mounted) return;
    final datos = await showDialog<Datos>(
      context: context,
      builder: (_) => DialogoDatos(
        titulo: 'Verificar que es tuyo',
        boton: 'Verificar',
        pregunta: (it.pregunta ?? '').isEmpty ? null : it.pregunta,
        nombre: perfil.nombre,
        contacto: perfil.contacto,
      ),
    );
    if (datos == null || !context.mounted) return;
    final resultado = await ref
        .read(reclamoProvider(itemId).notifier)
        .verificar(datos.respuesta, por: '${datos.nombre} · ${datos.contacto}');
    if (!context.mounted) return;
    final quedan = maxIntentos - (ref.read(intentosProvider)[itemId] ?? 0);
    final mensaje = switch (resultado) {
      ResultadoReclamo.verificado => '✅ Verificado, objeto reclamado',
      ResultadoReclamo.incorrecto =>
        '❌ Respuesta incorrecta. Intentos restantes: $quedan',
      ResultadoReclamo.bloqueado =>
        'Superaste los $maxIntentos intentos para este objeto.',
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
      filas.add(
        Entrada(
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
        ),
      );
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
              child: Text(
                'Posibles coincidencias',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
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
              item: it,
              width: double.infinity,
              height: 240,
              radius: 24,
            ),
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
                      child: Text(
                        'Texto en la foto: ${it.textoOcr}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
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
          if (it.autorNombre.isNotEmpty || it.reclamadoPor.isNotEmpty)
            Tarjeta(
              child: Column(
                children: [
                  if (it.autorNombre.isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline),
                      title: SelectableText(
                        '${it.autorNombre} · ${it.autorContacto}',
                      ),
                      subtitle: const Text('Publicado por'),
                    ),
                  if (it.reclamadoPor.isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_user_outlined),
                      title: SelectableText(it.reclamadoPor),
                      subtitle: const Text('Reclamado por'),
                    ),
                ],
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_user),
                  label: Text(
                    verificando ? 'Verificando…' : 'Es mío, reclamar',
                  ),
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
