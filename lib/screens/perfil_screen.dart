import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../services/nube_service.dart';
import '../services/preferencias_service.dart';
import '../widgets/animados.dart';
import '../widgets/tarjeta.dart';
import 'onboarding_screen.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
          Tarjeta(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Modo oscuro'),
              value: oscuro,
              subtitle: const Text('Tu preferencia se conserva al reiniciar.'),
              onChanged: (activo) async {
                final modo = activo ? ThemeMode.dark : ThemeMode.light;
                final ok = await PreferenciasService.guardarTema(modo);
                if (ok) { temaNotifier.value = modo; }
                else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No se pudo guardar el tema.')));
                }
              },
            ),
          ),
          const SizedBox(height: 12),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(NubeService.disponible
                  ? Icons.cloud_done_outlined
                  : Icons.cloud_off_outlined),
              title: Text(NubeService.disponible
                  ? 'Datos compartidos'
                  : 'Solo en este teléfono'),
              subtitle: Text(NubeService.disponible
                  ? 'Los reportes se comparten entre celulares.'
                  : 'Activa la nube para compartir reportes entre celulares.'),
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
