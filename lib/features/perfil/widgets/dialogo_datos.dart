import 'package:flutter/material.dart';
import 'package:ucb_perdidos/core/utils/validadores.dart';

typedef Datos = ({String nombre, String contacto, String respuesta});

/// Pide nombre y contacto. Si recibe [pregunta], también pide la respuesta.
class DialogoDatos extends StatefulWidget {
  final String titulo;
  final String boton;
  final String? pregunta;
  final String nombre;
  final String contacto;

  const DialogoDatos({
    super.key,
    required this.titulo,
    required this.boton,
    this.pregunta,
    this.nombre = '',
    this.contacto = '',
  });

  @override
  State<DialogoDatos> createState() => _DialogoDatosState();
}

class _DialogoDatosState extends State<DialogoDatos> {
  final _formulario = GlobalKey<FormState>();
  late var _nombre = widget.nombre;
  late var _contacto = widget.contacto;
  var _respuesta = '';

  void _aceptar() {
    if (!_formulario.currentState!.validate()) return;
    Navigator.pop<Datos>(context, (
      nombre: _nombre.trim(),
      contacto: _contacto.trim(),
      respuesta: _respuesta,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      scrollable: true,
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: _nombre,
              onChanged: (v) => _nombre = v,
              validator: validarNombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre completo'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: _contacto,
              onChanged: (v) => _contacto = v,
              validator: validarContacto,
              decoration: const InputDecoration(labelText: 'Celular o correo'),
            ),
            if (widget.pregunta != null) ...[
              const SizedBox(height: 16),
              Text(widget.pregunta!),
              const SizedBox(height: 8),
              TextFormField(
                onChanged: (v) => _respuesta = v,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Respondé la pregunta.' : null,
                decoration: const InputDecoration(labelText: 'Tu respuesta'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _aceptar, child: Text(widget.boton)),
      ],
    );
  }
}
