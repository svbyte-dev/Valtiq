import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/crypto_service.dart';

/// En un archivo aparte: necesita empezar sin ninguna clave cargada.
void main() {
  final mensajero =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const canal = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  test('con el almacén seguro roto la app abre, la contraseña del correo no '
      'se borra y vuelve a servir cuando el almacén responde', () async {
    const contrasena = 'clave ñ 123';
    final clave = enc.Key.fromSecureRandom(32);
    final iv = enc.IV.fromSecureRandom(12);
    final cifrada = enc.Encrypter(
      enc.AES(clave, mode: enc.AESMode.gcm),
    ).encrypt(contrasena, iv: iv);
    var roto = true;
    mensajero.setMockMethodCallHandler(canal, (l) async {
      if (roto) throw PlatformException(code: 'Exception encountered');
      return l.method == 'read' ? clave.base64 : null;
    });
    final real = CryptoService.usaAlmacenSeguroOverride;
    CryptoService.usaAlmacenSeguroOverride = () => true;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      CryptoService.usaAlmacenSeguroOverride = real;
      mensajero.setMockMethodCallHandler(canal, null);
      await db.close();
    });
    final dao = db.configSmtpDao;
    await db
        .update(db.configSmtps)
        .write(
          ConfigSmtpsCompanion(
            contrasenaEncriptada: Value(
              '${base64.encode(iv.bytes)}:${cifrada.base64}',
            ),
            tieneContrasena: const Value(true),
          ),
        );
    Future<void> guardar({String? contrasena}) => dao.guardarConfig(
      servidor: 'smtp.correo.co',
      puerto: 587,
      usuario: 'íñigo@correo.co',
      contrasena: contrasena,
      correoDestino: 'íñigo@correo.co',
      nombreRemitente: 'Valtiq',
      ssl: true,
      habilitado: true,
    );

    await CryptoService.init();
    expect(await dao.getPassword(), isNull);
    // Lo que no necesita la clave se guarda; una contraseña nueva, no.
    await guardar();
    await expectLater(guardar(contrasena: 'otra'), throwsStateError);
    final config = await dao.getConfig();
    expect(config.servidor, 'smtp.correo.co');
    expect(config.tieneContrasena, isTrue);

    roto = false;
    expect(await dao.getPassword(), contrasena);
    expect(CryptoService.claveFueRegenerada, isFalse);
  });
}
