import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ucb_perdidos/models/item.dart';
import 'package:ucb_perdidos/services/busqueda_service.dart';
import 'package:ucb_perdidos/providers/reportes_provider.dart';

enum TipoReporte { todos, perdidos, encontrados }

class Filtros {
  final String texto;
  final String? categoria;
  final TipoReporte tipo;
  const Filtros({
    this.texto = '',
    this.categoria,
    this.tipo = TipoReporte.todos,
  });

  bool get activos =>
      texto.trim().isNotEmpty || categoria != null || tipo != TipoReporte.todos;
}

final filtrosProvider = NotifierProvider<ControlFiltros, Filtros>(
  ControlFiltros.new,
);

class ControlFiltros extends Notifier<Filtros> {
  @override
  Filtros build() => const Filtros();

  void buscar(String texto) => state = Filtros(
        texto: texto,
        categoria: state.categoria,
        tipo: state.tipo,
      );
  void categoria(String? valor) =>
      state = Filtros(texto: state.texto, categoria: valor, tipo: state.tipo);
  void tipo(TipoReporte valor) => state = Filtros(
        texto: state.texto,
        categoria: state.categoria,
        tipo: valor,
      );
  void limpiar() => state = const Filtros();
}

final filtradosProvider = Provider<List<Item>>((ref) {
  final filtros = ref.watch(filtrosProvider);
  final base = ref.watch(itemsProvider).where(
        (i) => switch (filtros.tipo) {
          TipoReporte.todos => true,
          TipoReporte.perdidos => !i.encontrado,
          TipoReporte.encontrados => i.encontrado,
        },
      );
  return List.unmodifiable(
    BusquedaService.buscar(
      base.toList(),
      filtros.texto.trim(),
      categoria: filtros.categoria,
    ),
  );
});
