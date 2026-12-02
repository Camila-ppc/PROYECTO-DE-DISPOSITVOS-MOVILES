import 'package:flutter/material.dart';
import '../models/item.dart';
import '../theme/app_theme.dart';
import '../widgets/animados.dart';
import '../widgets/tarjeta.dart';

class _Insignia {
  final String nombre;
  final int meta;
  final IconData icono;
  const _Insignia(this.nombre, this.meta, this.icono);
}

const _insignias = [
  _Insignia('Primer hallazgo', 1, Icons.emoji_events),
  _Insignia('Buen samaritano', 3, Icons.volunteer_activism),
  _Insignia('Héroe del campus', 5, Icons.shield),
];

class PerfilScreen extends StatelessWidget {
  final List<Item> items;
  const PerfilScreen({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final hallazgos = items.where((i) => i.encontrado).length;
    final perdidos = items.length - hallazgos;
    final puntos = hallazgos * 10 + perdidos * 2;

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
                const Text('Estudiante UCB',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text('Universidad Católica Boliviana',
                    style: TextStyle(color: cs.onSurface.withAlpha(150))),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Entrada(
            indice: 1,
            child: Tarjeta(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ContadorAnimado(
                    valor: puntos,
                    style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        color: cs.primary),
                  ),
                  const Text('puntos'),
                  const SizedBox(height: 6),
                  Text(
                    '10 puntos por cada objeto encontrado que publicás, 2 por cada reporte de pérdida.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12, color: cs.onSurface.withAlpha(150)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Insignias',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < _insignias.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Entrada(
                    indice: i + 2,
                    child: _insignia(
                        context, _insignias[i], hallazgos >= _insignias[i].meta),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Tarjeta(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Modo oscuro'),
              value: oscuro,
              onChanged: (v) =>
                  temaNotifier.value = v ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
        ],
      ),
    );
  }

  Widget _insignia(BuildContext context, _Insignia ins, bool lograda) {
    final cs = Theme.of(context).colorScheme;
    return Tarjeta(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: lograda ? ucbDorado : cs.onSurface.withAlpha(25),
            ),
            child: Icon(ins.icono,
                color: lograda ? textoSobreDorado : cs.onSurface.withAlpha(90)),
          ),
          const SizedBox(height: 8),
          Text(ins.nombre,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: lograda ? null : cs.onSurface.withAlpha(120))),
          Text(lograda ? '¡Lograda!' : '${ins.meta} hallazgos',
              style:
                  TextStyle(fontSize: 11, color: cs.onSurface.withAlpha(130))),
        ],
      ),
    );
  }
}
