import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers/onboarding_provider.dart';
import 'providers/tema_provider.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PerdidosApp()));
}

class PerdidosApp extends ConsumerWidget {
  const PerdidosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = ref.watch(temaProvider);
    final visto = ref.watch(onboardingVistoProvider);
    if (tema.isLoading || visto.isLoading) return const SizedBox.shrink();
    return MaterialApp(
      title: 'UCB Perdidos',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro(),
      darkTheme: AppTheme.oscuro(),
      themeMode: tema.value ?? ThemeMode.system,
      home:
          visto.value == false ? const OnboardingScreen() : const HomeScreen(),
    );
  }
}
