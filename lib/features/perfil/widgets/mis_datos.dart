import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/features/perfil/widgets/dialogo_datos.dart';
import 'package:ucb_perdidos/providers/perfil_provider.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';

/// Muestra y permite editar el nombre y contacto del usuario.
class MisDatos extends ConsumerWidget {
  const MisDatos({super.key});

  Future<void> _editar(BuildContext context, WidgetRef ref) async {
    final actual = await ref.read(perfilProvider.future);
    if (!context.mounted) return;
    final datos = await showDialog<Datos>(
      context: context,
      builder: (_) => DialogoDatos(
        titulo: 'Mis datos',
        boton: 'Guardar',
        nombre: actual.nombre,
        contacto: actual.contacto,
      ),
    );
    if (datos == null || !context.mounted) return;
    final ok = await ref
        .read(perfilProvider.notifier)
        .guardar(datos.nombre, datos.contacto);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron guardar tus datos.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(perfilProvider).value;
    final vacio = perfil == null || perfil.nombre.isEmpty;
    return Tarjeta(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: Text(vacio ? 'Agregá tu nombre y contacto' : perfil.nombre),
        subtitle: Text(
          vacio ? 'Así pueden devolverte tus cosas.' : perfil.contacto,
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _editar(context, ref),
      ),
    );
  }
}
