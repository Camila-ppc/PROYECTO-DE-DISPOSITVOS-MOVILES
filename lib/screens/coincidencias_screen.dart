import 'package:flutter/material.dart';
import '../models/item.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/icono_destacado.dart';
import '../widgets/pista_coincidencia.dart';
import '../widgets/tarjeta.dart';

/// Par de reportes de un objeto perdido y uno encontrado.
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
    res.sort(
        (a, b) => b.coincidencia.puntaje.compareTo(a.coincidencia.puntaje));
    return res;
  }
}

class CoincidenciasScreen extends StatelessWidget {
  final List<Item> items;
  final void Function(Item) onAbrir;
  const CoincidenciasScreen(
      {super.key, required this.items, required this.onAbrir});

  Widget _tarjeta(ParCoincidencia par, int i) {
    return Entrada(
      indice: i,
      child: Tarjeta(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, espacio) {
                final perdido = ReporteComparado(item: par.perdido);
                final encontrado = ReporteComparado(item: par.encontrado);
                if (espacio.maxWidth >= 520 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 21) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: perdido),
                      const SizedBox(width: 20),
                      Expanded(child: encontrado),
                    ],
                  );
                }
                return Column(
                  children: [perdido, const Divider(height: 20), encontrado],
                );
              },
            ),
            const SizedBox(height: 14),
            PistaCoincidencia(coincidencia: par.coincidencia),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                  onPressed: () => onAbrir(par.encontrado),
                  child: const Text('Abrir reporte encontrado'),
                ),
                OutlinedButton(
                  onPressed: () => onAbrir(par.perdido),
                  child: const Text('Abrir reporte perdido'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final lista = ParCoincidencia.calcular(items);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: anchoContenido),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Row(
                children: [
                  const IconoDestacado(Icons.compare_arrows),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text('Posibles coincidencias',
                          style: tema.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (lista.isEmpty)
                const Tarjeta(
                  padding: EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Todavía no hay coincidencias',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text(
                          'Cada vez que publicás, la app busca reportes parecidos del tipo contrario.'),
                    ],
                  ),
                )
              else
                for (var i = 0; i < lista.length; i++) _tarjeta(lista[i], i),
            ],
          ),
        ),
      ),
    );
  }
}
