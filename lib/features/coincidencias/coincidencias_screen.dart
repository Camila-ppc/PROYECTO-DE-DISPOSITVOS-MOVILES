import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/coincidencias_provider.dart';
import 'package:ucb_perdidos/features/detalle/detalle_screen.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/widgets/animados.dart';
import 'package:ucb_perdidos/widgets/icono_destacado.dart';
import 'package:ucb_perdidos/widgets/pista_coincidencia.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class CoincidenciasScreen extends ConsumerWidget {
  const CoincidenciasScreen({super.key});

  Widget _tarjeta(BuildContext context, ParCoincidencia par, int i) {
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
                  onPressed: () => Navigator.push(
                    context,
                    rutaSuave(DetalleScreen(itemId: par.encontrado.id)),
                  ),
                  child: const Text('Abrir reporte encontrado'),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    rutaSuave(DetalleScreen(itemId: par.perdido.id)),
                  ),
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
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final lista = ref.watch(coincidenciasProvider);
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
                      child: Text(
                        'Posibles coincidencias',
                        style: tema.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
                      Text(
                        'Todavía no hay coincidencias',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Cada vez que publicás, la app busca reportes parecidos del tipo contrario.',
                      ),
                    ],
                  ),
                )
              else
                for (var i = 0; i < lista.length; i++)
                  _tarjeta(context, lista[i], i),
            ],
          ),
        ),
      ),
    );
  }
}
