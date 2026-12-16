import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/providers/onboarding_provider.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/widgets/animados.dart';
import 'package:ucb_perdidos/widgets/lupa_animada.dart';
import 'package:ucb_perdidos/features/inicio/home_screen.dart';

class _PaginaOnboarding {
  final String titulo;
  final String texto;
  const _PaginaOnboarding(this.titulo, this.texto);
}

const _paginas = [
  _PaginaOnboarding(
    'Encuentra lo que perdiste',
    'Publica lo que perdiste o encontraste en la universidad y revisa los reportes de todo el campus.',
  ),
  _PaginaOnboarding(
    'La IA hace el trabajo',
    'Saca una foto: la IA reconoce el objeto, lo clasifica y lee el texto que tenga.',
  ),
  _PaginaOnboarding(
    'Te avisamos al instante',
    'Cuando aparezca una coincidencia recibirás un aviso y podrás reclamarlo con una pregunta de verificación.',
  ),
];

/// Bienvenida de 3 pantallas. Se muestra la primera vez que se abre la app
/// (y desde Perfil → "Ver tutorial").
class OnboardingScreen extends ConsumerStatefulWidget {
  final bool desdePerfil;
  const OnboardingScreen({super.key, this.desdePerfil = false});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pc = PageController();

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _terminar() async {
    final terminado = await ref.read(onboardingProvider.notifier).terminar();
    if (!mounted || !terminado) return;
    if (widget.desdePerfil) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(context, rutaSuave(const HomeScreen()));
    }
  }

  void _siguiente() {
    if (ref.read(onboardingProvider) == _paginas.length - 1) {
      _terminar();
    } else {
      _pc.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _indicador(int pagina) {
    final cs = Theme.of(context).colorScheme;
    const segmento = 34.0;
    return Container(
      width: segmento * _paginas.length,
      height: 10,
      decoration: BoxDecoration(
        color: cs.onSurface.withAlpha(30),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            left: segmento * pagina,
            child: Container(
              width: segmento,
              height: 10,
              decoration: BoxDecoration(
                color: ucbDorado,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pagina = ref.watch(onboardingProvider);
    final ultima = pagina == _paginas.length - 1;
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
                    child: Opacity(
                      opacity: ultima ? 0 : 1,
                      child: TextButton(
                        onPressed: ultima ? null : _terminar,
                        child: const Text('Omitir'),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: _paginas.length,
                    onPageChanged: ref.read(onboardingProvider.notifier).ir,
                    itemBuilder: (_, i) => LayoutBuilder(
                      builder: (context, caja) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: caja.maxHeight,
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IlustracionOnboarding(pagina: i),
                                const SizedBox(height: 28),
                                Text(
                                  _paginas[i].titulo,
                                  textAlign: TextAlign.center,
                                  style: tema.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _paginas[i].texto,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    height: 1.4,
                                    color: tema.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _indicador(pagina),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ultima
                        ? FilledButton.icon(
                            onPressed: _siguiente,
                            icon: const Icon(Icons.check),
                            label: const Text('Empezar'),
                          )
                        : OutlinedButton(
                            onPressed: _siguiente,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Siguiente'),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
