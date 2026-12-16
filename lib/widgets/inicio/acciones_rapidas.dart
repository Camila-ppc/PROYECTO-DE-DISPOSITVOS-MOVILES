import 'package:flutter/material.dart';

/// Los dos botones principales de la pantalla de inicio.
class AccionesRapidas extends StatelessWidget {
  final ValueChanged<bool>? onElegir; // true = encontré algo

  const AccionesRapidas({super.key, required this.onElegir});

  @override
  Widget build(BuildContext context) {
    final elegir = onElegir;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: elegir == null ? null : () => elegir(false),
              icon: const Icon(Icons.search),
              label: const Text('Perdí algo'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: elegir == null ? null : () => elegir(true),
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Encontré algo'),
            ),
          ),
        ],
      ),
    );
  }
}
