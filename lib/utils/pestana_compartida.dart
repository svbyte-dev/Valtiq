import 'package:flutter/widgets.dart';

/// Pestaña elegida de una sección. Si la sección recibe [pestanaDeAfuera],
/// otra pantalla también puede cambiarla (las tarjetas de Inicio); si no, la
/// lleva ella sola.
mixin PestanaCompartida<T extends StatefulWidget> on State<T> {
  ValueNotifier<int>? get pestanaDeAfuera;

  late final ValueNotifier<int> _elegida =
      pestanaDeAfuera ?? ValueNotifier<int>(0);

  int get pestana => _elegida.value;
  set pestana(int i) => _elegida.value = i;

  void _alCambiar() => setState(() {});

  @override
  void initState() {
    super.initState();
    _elegida.addListener(_alCambiar);
  }

  @override
  void dispose() {
    _elegida.removeListener(_alCambiar);
    super.dispose();
  }
}
