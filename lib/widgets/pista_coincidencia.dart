import 'package:flutter/material.dart';

import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/widgets/estado_chip.dart';
import 'package:ucb_perdidos/widgets/icono_destacado.dart';
import 'package:ucb_perdidos/widgets/item_imagen.dart';

class ReporteComparado extends StatelessWidget {
  final Item item;

  const ReporteComparado({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ItemImagen(item: item, width: 56, height: 56),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstadoChip(item: item),
              const SizedBox(height: 4),
              Text(item.titulo, style: tema.textTheme.titleMedium),
              if (item.lugar.isNotEmpty)
                Text(
                  item.lugar,
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class PistaCoincidencia extends StatelessWidget {
  final Coincidencia coincidencia;

  const PistaCoincidencia({super.key, required this.coincidencia});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final motivo = coincidencia.motivo.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tema.colorScheme.primary.withAlpha(16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconoDestacado(Icons.auto_awesome_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${coincidencia.puntaje}% de similitud',
                  style: tema.textTheme.titleMedium?.copyWith(
                    color: tema.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Por qué se parecen', style: tema.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            motivo.isEmpty
                ? 'No hay un motivo registrado. Revisá las fotos, descripciones y lugares.'
                : motivo,
          ),
          const SizedBox(height: 8),
          Text(
            'Tomá el porcentaje como una pista y compará los detalles.',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
