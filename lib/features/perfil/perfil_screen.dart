import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/features/perfil/widgets/mis_datos.dart';
import 'package:ucb_perdidos/providers/sincronizacion_provider.dart';
import 'package:ucb_perdidos/providers/tema_provider.dart';
import 'package:ucb_perdidos/widgets/animados.dart';
import 'package:ucb_perdidos/widgets/tarjeta.dart';
import 'package:ucb_perdidos/features/onboarding/onboarding_screen.dart';

class PerfilScreen extends ConsumerWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(sincronizacionProvider);
    final (titulo, descripcion) = switch (estado) {
      EstadoNube.local => (
          'Solo en este teléfono',
          'Esta versión se compiló sin la configuración de Supabase.',
        ),
      EstadoNube.conectando => (
          'Conectando con Supabase',
          'Esperando la primera descarga de reportes.',
        ),
      EstadoNube.sincronizado => (
          'Datos compartidos',
          'Los reportes se comparten entre celulares.',
        ),
      EstadoNube.errorDescarga => (
          'No se pudo consultar Supabase',
          'Revisá la conexión y la configuración. Se reintentará automáticamente.',
        ),
      EstadoNube.pendiente => (
          'Sincronización pendiente',
          'Hay cambios que aún no se pudieron guardar o subir.',
        ),
    };
    final tema = Theme.of(context);
    final oscuro = tema.brightness == Brightness.dark;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Entrada(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: ucbDorado,
                  child: Icon(Icons.person, size: 44, color: textoSobreDorado),
                ),
                const SizedBox(height: 10),
                Text(
                  'Estudiante UCB',
                  style: tema.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                Text(
                  'Universidad Católica Boliviana',
                  style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const MisDatos(),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Modo oscuro'),
              value: oscuro,
              subtitle: const Text('Tu preferencia se conserva al reiniciar.'),
              onChanged: (activo) async {
                final modo = activo ? ThemeMode.dark : ThemeMode.light;
                final ok = await ref.read(temaProvider.notifier).cambiar(modo);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No se pudo guardar el tema.'),
                    ),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                estado == EstadoNube.sincronizado
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
              ),
              title: Text(titulo),
              subtitle: Text(descripcion),
            ),
          ),
          const SizedBox(height: 12),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.travel_explore),
              title: const Text('Ver tutorial'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                rutaSuave(const OnboardingScreen(desdePerfil: true)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
