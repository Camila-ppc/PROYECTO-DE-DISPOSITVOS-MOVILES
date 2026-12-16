import 'package:flutter/material.dart';

class MensajeEstado extends StatelessWidget {
  final String texto;
  final bool error;

  const MensajeEstado(this.texto, {super.key, this.error = false});

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Text(
        texto,
        style: TextStyle(
          color: error ? colores.error : colores.onSurfaceVariant,
        ),
      ),
    );
  }
}
