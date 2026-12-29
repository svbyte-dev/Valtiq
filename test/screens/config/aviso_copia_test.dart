import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valtiq/main.dart' as app;
import 'package:valtiq/screens/config/permiso_almacen.dart';
import 'package:valtiq/services/respaldo_automatico.dart';
import 'package:valtiq/theme/theme.dart';

void main() {
  final aviso = find.textContaining('No se pudo guardar la copia automática');
  final resultado = RespaldoAutomatico.ultimoResultado;

  void limpiar() {
    resultado.value = null;
    app.sesionAbiertaNotifier.value = true;
    RespaldoAutomatico.almacenDePrueba = null;
  }

  setUp(limpiar);
  tearDown(limpiar);

  Future<void> montar(WidgetTester tester) async {
    late BuildContext contexto;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (ctx) {
            contexto = ctx;
            return const Scaffold();
          },
        ),
      ),
    );
    vigilarCopiaAutomatica(contexto);
    await tester.pumpAndSettle();
  }

  testWidgets('si la copia falla lo dice, una sola vez por sesión', (
    tester,
  ) async {
    await montar(tester);
    resultado.value = ResultadoRespaldo.guardado;
    await tester.pumpAndSettle();
    expect(aviso, findsNothing);

    resultado.value = ResultadoRespaldo.error;
    await tester.pumpAndSettle();
    expect(aviso, findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 9));
    expect(aviso, findsNothing);

    resultado.value = ResultadoRespaldo.guardado;
    resultado.value = ResultadoRespaldo.error;
    await tester.pumpAndSettle();
    expect(aviso, findsNothing);
  });

  testWidgets('si ya había fallado antes de abrir la pantalla, también', (
    tester,
  ) async {
    resultado.value = ResultadoRespaldo.error;
    await montar(tester);
    expect(aviso, findsOneWidget);
  });

  testWidgets('con la app bloqueada o en segundo plano espera a que se vea', (
    tester,
  ) async {
    await montar(tester);
    app.sesionAbiertaNotifier.value = false;
    resultado.value = ResultadoRespaldo.error;
    await tester.pumpAndSettle();
    expect(aviso, findsNothing);

    app.sesionAbiertaNotifier.value = true;
    await tester.pumpAndSettle();
    expect(aviso, findsOneWidget);
  });

  testWidgets('si falló y se arregló antes de verse, no dice nada', (
    tester,
  ) async {
    await montar(tester);
    app.sesionAbiertaNotifier.value = false;
    resultado.value = ResultadoRespaldo.error;
    resultado.value = ResultadoRespaldo.guardado;
    app.sesionAbiertaNotifier.value = true;
    await tester.pumpAndSettle();
    expect(aviso, findsNothing);
  });

  testWidgets('sin permiso (Android 6 a 9) explica y lo pide, sin el otro '
      'aviso', (tester) async {
    const canal = MethodChannel('valtiq/respaldos');
    final mensajero = tester.binding.defaultBinaryMessenger;
    mensajero.setMockMethodCallHandler(canal, (call) async => 'pedir');
    addTearDown(() => mensajero.setMockMethodCallHandler(canal, null));
    RespaldoAutomatico.almacenDePrueba = AlmacenAndroid();

    await montar(tester);
    resultado.value = ResultadoRespaldo.sinPermiso;
    await tester.pumpAndSettle();
    expect(find.text('Permiso para guardar tu copia'), findsOneWidget);
    expect(aviso, findsNothing);
  });
}
