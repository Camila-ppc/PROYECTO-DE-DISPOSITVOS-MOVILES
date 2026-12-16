import 'package:flutter_riverpod/flutter_riverpod.dart';

final navegacionProvider = NotifierProvider<Navegacion, int>(Navegacion.new);

class Navegacion extends Notifier<int> {
  @override
  int build() => 0;

  void seleccionar(int indice) => state = indice;
}
