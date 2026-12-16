import 'package:flutter/material.dart';
import 'package:ucb_perdidos/models/item.dart';

class EstadoChip extends StatelessWidget {
  final Item item;
  const EstadoChip({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    String t;
    Color c;
    IconData ic;
    if (item.reclamado) {
      t = 'Reclamado';
      c = oscuro ? Colors.blueGrey.shade100 : Colors.blueGrey.shade800;
      ic = Icons.check_circle;
    } else if (item.encontrado) {
      t = 'Encontrado';
      c = oscuro ? Colors.green.shade200 : Colors.green.shade900;
      ic = Icons.inventory_2;
    } else {
      t = 'Perdido';
      c = oscuro ? Colors.red.shade200 : Colors.red.shade900;
      ic = Icons.search;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withAlpha(35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ic, size: 13, color: c),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              t,
              style: TextStyle(
                color: c,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
