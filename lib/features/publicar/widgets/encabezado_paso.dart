import 'package:flutter/material.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/providers/publicacion_provider.dart';
import 'package:ucb_perdidos/widgets/icono_destacado.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

class EncabezadoPaso extends StatelessWidget {
  final Borrador b;

  const EncabezadoPaso(this.b, {super.key});

  @override
  Widget build(BuildContext context) {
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
                    Text(
                      'Paso ${b.paso + 1} de ${titulos.length}',
                      style: tema.textTheme.labelLarge?.copyWith(
                        color: tema.colorScheme.primary,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        titulos[b.paso],
                        style: tema.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
}
