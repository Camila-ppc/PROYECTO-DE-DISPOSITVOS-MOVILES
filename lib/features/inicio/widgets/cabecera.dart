import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/core/theme/app_theme.dart';
import 'package:ucb_perdidos/providers/alertas_provider.dart';
import 'package:ucb_perdidos/providers/filtros_provider.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';

/// Encabezado azul con el título, los avisos y el buscador.
class Cabecera extends ConsumerWidget {
  final TextEditingController controlador;
  final VoidCallback onAvisos;

  const Cabecera({
    super.key,
    required this.controlador,
    required this.onAvisos,
  });

  Widget _barraSuperior(BuildContext context, WidgetRef ref) {
    final disponible = ref.watch(
      reportesProvider.select((d) => d.hasValue && !d.isLoading),
    );
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: ucbDorado,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.travel_explore,
            size: 23,
            color: textoSobreDorado,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'UCB Perdidos',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          tooltip: 'Avisos',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white.withAlpha(24),
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white60,
          ),
          icon: Consumer(
            builder: (_, ref, icono) {
              final sinLeer = ref.watch(pendientesProvider);
              return Badge(
                isLabelVisible: sinLeer > 0,
                label: Text('$sinLeer'),
                child: icono,
              );
            },
            child: const Icon(Icons.notifications_outlined),
          ),
          onPressed: disponible ? onAvisos : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ucbAzul, ucbAzulOscuro],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: ucbAzulOscuro.withAlpha(40),
            offset: const Offset(0, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -96,
            right: -45,
            child: Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withAlpha(24),
                  width: 22,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _barraSuperior(context, ref),
                const SizedBox(height: 10),
                TextField(
                  controller: controlador,
                  onChanged: ref.read(filtrosProvider.notifier).buscar,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Buscar un objeto',
                    hintText: 'Nombre, descripción o lugar',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: controlador.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar búsqueda',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              controlador.clear();
                              ref.read(filtrosProvider.notifier).buscar('');
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
