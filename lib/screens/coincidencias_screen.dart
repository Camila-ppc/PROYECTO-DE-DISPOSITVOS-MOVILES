import 'package:flutter/material.dart';
import '../models/item.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/item_imagen.dart';
import '../widgets/tarjeta.dart';

/// Par (perdido, encontrado) que la IA considera posible coincidencia.
class ParCoincidencia {
  final Item perdido;
  final Item encontrado;
  final Coincidencia coincidencia;
  const ParCoincidencia(this.perdido, this.encontrado, this.coincidencia);

  static List<ParCoincidencia> calcular(List<Item> items) {
    final porId = {for (final i in items) i.id: i};
    final res = <ParCoincidencia>[];
    for (final p in items.where((i) => !i.encontrado && !i.reclamado)) {
      for (final c in p.coincidencias) {
        final e = porId[c.itemId];
        if (e == null || !e.encontrado || e.reclamado) continue;
        res.add(ParCoincidencia(p, e, c));
      }
    }
    res.sort((a, b) => b.coincidencia.puntaje.compareTo(a.coincidencia.puntaje));
    return res;
  }
}

class CoincidenciasScreen extends StatelessWidget {
  final List<Item> items;
  final void Function(Item) onAbrir;
  const CoincidenciasScreen(
      {super.key, required this.items, required this.onAbrir});

  Color _colorScore(BuildContext context, int p) {
    if (p >= 80) return Colors.green.shade600;
    if (p >= 65) return Colors.amber.shade700;
    return Theme.of(context).colorScheme.primary;
  }

  Widget _lado(String etiqueta, Item it, Color color) {
    return Column(
      children: [
        ItemImagen(item: it, width: double.infinity, height: 100, radius: 14),
        const SizedBox(height: 6),
        Text(etiqueta,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.w800, color: color)),
        Text(it.titulo,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _tarjeta(BuildContext context, ParCoincidencia par, int i) {
    final p = par.coincidencia.puntaje;
    final color = _colorScore(context, p);
    final motivo = par.coincidencia.motivo;
    return Entrada(
      indice: i,
      child: Tarjeta(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                    child: _lado('PERDIDO', par.perdido, Colors.red.shade500)),
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 36, 8, 0),
                  child: Icon(Icons.compare_arrows),
                ),
                Expanded(
                    child: _lado(
                        'ENCONTRADO', par.encontrado, Colors.green.shade600)),
              ],
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: p / 100),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Column(
                children: [
                  Row(
                    children: [
                      const Text('Coincidencia'),
                      const Spacer(),
                      Text('${(v * 100).round()}%',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: color)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 10,
                      color: color,
                      backgroundColor: color.withAlpha(40),
                    ),
                  ),
                ],
              ),
            ),
            if (motivo.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(motivo,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withAlpha(170))),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => onAbrir(par.encontrado),
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('Ver objeto encontrado'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lista = ParCoincidencia.calcular(items);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Text('Coincidencias',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            'La IA compara lo perdido con lo encontrado y te avisa cuando parecen el mismo objeto.',
            style: TextStyle(color: cs.onSurface.withAlpha(170)),
          ),
          const SizedBox(height: 14),
          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Column(
                children: [
                  Icon(Icons.auto_awesome,
                      size: 56, color: ucbDorado.withAlpha(200)),
                  const SizedBox(height: 8),
                  const Text('Todavía no hay coincidencias ✨',
                      textAlign: TextAlign.center),
                ],
              ),
            )
          else
            for (var i = 0; i < lista.length; i++)
              _tarjeta(context, lista[i], i),
        ],
      ),
    );
  }
}
