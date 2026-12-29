import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/screens/lock/lock_screen.dart';
import 'package:valtiq/services/app_lock_service.dart';
import 'package:valtiq/theme/theme.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final overrideReal = AppLockService.usaAlmacenSeguroOverride;
  final relojReal = AppLockService.relojOverride;
  late Map<String, String> almacen;
  late bool almacenRoto;
  late int reloj;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    almacen = {};
    almacenRoto = false;
    reloj = const Duration(hours: 9).inMilliseconds;
    AppLockService.relojOverride = () => reloj;
    AppLockService.usaAlmacenSeguroOverride = () => true;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, (l) async {
      if (almacenRoto) throw PlatformException(code: 'roto');
      final clave = l.arguments['key'];
      switch (l.method) {
        case 'read':
          return almacen[clave];
        case 'write':
          almacen[clave] = l.arguments['value'];
        case 'delete':
          almacen.remove(clave);
      }
      return null;
    });
  });
  tearDown(() {
    AppLockService.usaAlmacenSeguroOverride = overrideReal;
    AppLockService.relojOverride = relojReal;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, null);
  });

  Future<SharedPreferences> prefs() => SharedPreferences.getInstance();

  void pasar(Duration d) => reloj += d.inMilliseconds;

  Future<void> fallar(int veces) async {
    for (var i = 0; i < veces; i++) {
      await AppLockService.verificarPin('0000');
    }
  }

  /// PIN creado con la versión anterior: hash y salt en las preferencias.
  Future<void> pinViejo(String pin) async {
    AppLockService.usaAlmacenSeguroOverride = () => false;
    await AppLockService.activarConPin(pin);
    AppLockService.usaAlmacenSeguroOverride = () => true;
  }

  group('almacén seguro', () {
    test('un PIN nuevo no deja su hash en las preferencias', () async {
      await AppLockService.activarConPin('2580');
      final p = await prefs();
      expect(p.getString('valtiq_lock_pin_hash'), isNull);
      expect(p.getString('valtiq_lock_pin_salt'), isNull);
      expect(almacen, hasLength(1));
      expect(await AppLockService.verificarPin('2580'), isTrue);
      expect(await AppLockService.verificarPin('2581'), isFalse);

      await AppLockService.cambiarPin('135790');
      expect(await AppLockService.verificarPin('2580'), isFalse);
      expect(await AppLockService.verificarPin('135790'), isTrue);
    });

    test('un PIN de la versión anterior se muda y sigue sirviendo', () async {
      await pinViejo('2580');
      expect(await AppLockService.verificarPin('2580'), isTrue);
      await AppLockService.protegerHash();
      expect((await prefs()).getString('valtiq_lock_pin_hash'), isNull);
      expect(almacen, hasLength(1));
      expect(await AppLockService.verificarPin('2580'), isTrue);
      expect(await AppLockService.pinPerdido(), isFalse);
    });

    test(
      'si el almacén falla al mudar, el PIN se queda donde estaba',
      () async {
        await pinViejo('2580');
        almacenRoto = true;
        await AppLockService.protegerHash();
        expect((await prefs()).getString('valtiq_lock_pin_hash'), isNotNull);
        expect(await AppLockService.verificarPin('2580'), isTrue);
      },
    );

    test('error pasajero al leer: avisa, no cuenta como fallo ni da el PIN '
        'por perdido', () async {
      await AppLockService.activarConPin('2580');
      almacenRoto = true;
      expect(
        await AppLockService.errorDePin('2580'),
        contains('Cierra y abre'),
      );
      expect(await AppLockService.pinPerdido(), isFalse);
      expect((await prefs()).getInt('valtiq_lock_fallos'), isNull);
      almacenRoto = false;
      expect(await AppLockService.errorDePin('2580'), isNull);
    });

    test('si falla tres veces seguidas al abrir, el PIN se da por perdido; '
        'una lectura buena en medio reinicia la cuenta', () async {
      await AppLockService.activarConPin('2580');
      almacenRoto = true;
      expect(await AppLockService.pinPerdido(), isFalse);
      expect(await AppLockService.pinPerdido(), isFalse);
      almacenRoto = false;
      expect(await AppLockService.pinPerdido(), isFalse);

      almacenRoto = true;
      expect(await AppLockService.pinPerdido(), isFalse);
      expect(await AppLockService.pinPerdido(), isFalse);
      expect(await AppLockService.pinPerdido(), isTrue);

      // Entrar desactiva el bloqueo; el PIN nuevo funciona aunque el almacén
      // siga fallando, y empieza la cuenta de cero.
      await AppLockService.desactivar();
      expect(await AppLockService.bloqueoActivo(), isFalse);
      await AppLockService.activarConPin('1470');
      expect(await AppLockService.pinPerdido(), isFalse);
      expect(await AppLockService.errorDePin('1470'), isNull);
      expect(await AppLockService.errorDePin('2580'), 'PIN incorrecto');
    });

    test('desactivar lo borra del almacén', () async {
      await AppLockService.activarConPin('2580');
      await AppLockService.desactivar();
      expect(almacen, isEmpty);
    });

    for (final (caso, valor) in [
      ('vacío', null),
      ('con el texto del plugin al reiniciarse', 'Data has been reset'),
    ]) {
      testWidgets('almacén $caso: la pantalla explica y deja entrar', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({'valtiq_lock_enabled': true});
        if (valor != null) almacen['valtiq_lock_pin'] = valor;
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var entro = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: LockScreen(onUnlocked: () => entro = true),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Tu celular perdió el PIN'), findsOneWidget);
        expect(entro, isFalse);
        await tester.tap(find.text('Entrar'));
        await tester.pumpAndSettle();
        expect(entro, isTrue);
        expect(await AppLockService.bloqueoActivo(), isFalse);
      });
    }
  });

  group('límite de intentos', () {
    setUp(() => AppLockService.activarConPin('2580'));

    test('4 fallos no hacen esperar; al 5.º ni el PIN correcto entra hasta '
        'que pasen 30 segundos', () async {
      await fallar(4);
      expect(await AppLockService.esperaRestante(), Duration.zero);
      expect(await AppLockService.errorDePin('0000'), contains('30 segundos'));
      expect(await AppLockService.errorDePin('2580'), contains('Demasiados'));

      pasar(const Duration(seconds: 31));
      expect(await AppLockService.errorDePin('2580'), isNull);
      expect((await prefs()).getInt('valtiq_lock_fallos'), isNull);
    });

    test('la espera crece y se queda en 15 minutos', () async {
      await fallar(5);
      for (final min in [1, 5, 15, 15]) {
        pasar(const Duration(minutes: 16));
        await fallar(1);
        expect(
          await AppLockService.errorDePin('0000'),
          'Demasiados intentos. Espera $min min.',
        );
      }
    });

    test('probar durante la espera no la alarga', () async {
      await fallar(5);
      pasar(const Duration(seconds: 20));
      await fallar(10);
      expect((await prefs()).getInt('valtiq_lock_fallos'), 5);
      expect((await AppLockService.esperaRestante()).inSeconds, lessThan(11));
    });

    test('reiniciar el dispositivo no salta la espera ni la alarga: cuenta el '
        'tiempo que lleva encendido', () async {
      await fallar(5);
      reloj = 12000;
      expect(await AppLockService.verificarPin('2580'), isFalse);
      expect(
        await AppLockService.esperaRestante(),
        const Duration(seconds: 18),
      );
      reloj = 30000;
      expect(await AppLockService.verificarPin('2580'), isTrue);
    });

    test('acertar borra los fallos anteriores', () async {
      await fallar(4);
      expect(await AppLockService.verificarPin('2580'), isTrue);
      await fallar(4);
      expect(await AppLockService.esperaRestante(), Duration.zero);
    });
  });

  test(
    'el reloj real avanza y es el tiempo de encendido, no la fecha',
    () async {
      final a = relojReal();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(relojReal() - a, inInclusiveRange(55, 2000));
      expect(a, lessThan(DateTime.now().millisecondsSinceEpoch ~/ 2));
    },
  );
}
