import 'package:flutter/material.dart';
import '../models/item.dart';

class EstadoChip extends StatelessWidget {
  final Item item;
  const EstadoChip({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    String t;
    Color c;
    IconData ic;
    if (item.reclamado) {
      t = 'Reclamado';
      c = Colors.blueGrey;
      ic = Icons.check_circle;
    } else if (item.encontrado) {
      t = 'Encontrado';
      c = Colors.green.shade600;
      ic = Icons.inventory_2;
    } else {
      t = 'Perdido';
      c = Colors.red.shade500;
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
          Text(t,
              style: TextStyle(
                  color: c, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
