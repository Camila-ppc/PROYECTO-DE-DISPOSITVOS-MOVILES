import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/preferencias_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { temaNotifier.value = await PreferenciasService.cargarTema(); }
  catch (_) { temaNotifier.value = ThemeMode.system; }
  final visto = await PreferenciasService.onboardingVisto();
  runApp(PerdidosApp(mostrarOnboarding: !visto));
}

class PerdidosApp extends StatelessWidget {
  /// true solo la primera vez que se abre la app.
  final bool mostrarOnboarding;
  const PerdidosApp({super.key, this.mostrarOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: temaNotifier,
      builder: (_, modo, __) => MaterialApp(
        title: 'UCB Perdidos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.claro(),
        darkTheme: AppTheme.oscuro(),
        themeMode: modo, // por defecto sigue el modo del teléfono
        home: mostrarOnboarding ? const OnboardingScreen() : const HomeScreen(),
      ),
    );
  }
}
