import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/services/preferencias_service.dart';

final onboardingVistoProvider = AsyncNotifierProvider<TutorialVisto, bool>(
  TutorialVisto.new,
);

class TutorialVisto extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => PreferenciasService.onboardingVisto();

  Future<void> marcarVisto() async {
    await PreferenciasService.marcarOnboardingVisto();
    if (ref.mounted) state = const AsyncData(true);
  }
}

final onboardingProvider = NotifierProvider.autoDispose<Onboarding, int>(
  Onboarding.new,
);

class Onboarding extends Notifier<int> {
  @override
  int build() => 0;

  void ir(int pagina) => state = pagina;
  bool _terminando = false;

  Future<bool> terminar() async {
    if (_terminando) return false;
    _terminando = true;
    await ref.read(onboardingVistoProvider.notifier).marcarVisto();
    return ref.mounted;
  }
}
