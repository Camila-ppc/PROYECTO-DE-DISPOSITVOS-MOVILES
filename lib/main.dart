import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/onboarding_provider.dart';
import 'package:ucb_perdidos/providers/tema_provider.dart';
import 'package:ucb_perdidos/features/inicio/home_screen.dart';
import 'package:ucb_perdidos/features/onboarding/onboarding_screen.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';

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
