import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/preferencias_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { temaNotifier.value = await PreferenciasService.cargarTema(); }
  catch (_) { temaNotifier.value = ThemeMode.system; }
  runApp(const PerdidosApp());
}

class PerdidosApp extends StatelessWidget {
  const PerdidosApp({super.key});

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
        home: const HomeScreen(),
      ),
    );
  }
}
