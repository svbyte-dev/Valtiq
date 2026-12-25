import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/reloj_sistema.dart';

/// Bloqueo de acceso a la app: PIN propio (hash+salt, nunca en texto plano)
/// como fallback universal en las 3 plataformas, más biometría/PIN del
/// sistema vía `local_auth` donde el SO lo soporte (Android/iOS/Windows —
/// sin soporte oficial en Linux).
///
/// Es un gate de UI: NO cifra ni desbloquea la clave AES real que protege la
/// contraseña SMTP (ver `CryptoService`): no se ata a esa clave para que un
/// fallo del bloqueo no deje inaccesible esa configuración.
abstract class AppLockService {
  static const _kEnabled = 'valtiq_lock_enabled';
  static const _kPinHash = 'valtiq_lock_pin_hash';
  static const _kPinSalt = 'valtiq_lock_pin_salt';
  static const _kUseBiometric = 'valtiq_lock_use_biometric';
  static const _kTimeoutSeconds = 'valtiq_lock_timeout_seconds';
  static const _kPinLargo = 'valtiq_lock_pin_largo';
  static const _kFallos = 'valtiq_lock_fallos';
  static const _kUltimoFallo = 'valtiq_lock_ultimo_fallo';
  static const _kLecturasFallidas = 'valtiq_lock_lecturas_fallidas';

  /// Entrada del almacén seguro: "salt:hash".
  static const _kPinSeguro = 'valtiq_lock_pin';
  static const _almacenSeguro = FlutterSecureStorage();

  /// En Android/iOS el hash del PIN vive en Keystore/Keychain, así que
  /// copiar los archivos de la app no alcanza para probar PINes. En PC no
  /// hay un almacén equivalente confiable y sigue en las preferencias.
  @visibleForTesting
  static bool Function() usaAlmacenSeguroOverride = () =>
      Platform.isAndroid || Platform.isIOS;

  /// Reloj de las esperas y del tiempo fuera de la app: no lo mueve cambiar
  /// la fecha del dispositivo.
  @visibleForTesting
  static int Function() relojOverride = milisegundosDesdeEncendido;

  /// Veces seguidas sin poder leer el PIN guardado para darlo por perdido.
  static const _lecturasHastaPerdido = 3;

  /// Fallos permitidos antes de empezar a esperar.
  static const _fallosLibres = 5;

  /// Espera después del 5.º fallo, el 6.º, etc.; la última se repite.
  static const _esperas = [
    Duration(seconds: 30),
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 15),
  ];

  /// Largo permitido de un PIN NUEVO. Al verificar se acepta hasta
  /// [largoMaximoVerificar], por si alguien creó uno más largo antes de
  /// que existiera este tope (el campo de texto viejo no tenía límite).
  static const largoMinimo = 4;
  static const largoMaximo = 8;
  static const largoMaximoVerificar = 16;

  static const timeoutPorDefecto = Duration(seconds: 30);

  static final LocalAuthentication _localAuth = LocalAuthentication();

  static Future<bool> bloqueoActivo() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kEnabled) ?? false;
  }

  static Future<bool> usaBiometria() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kUseBiometric) ?? true;
  }

  static Future<void> setUsaBiometria(bool valor) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUseBiometric, valor);
  }

  static Future<Duration> timeoutReloqueo() async {
    final prefs = await SharedPreferences.getInstance();
    final segundos =
        prefs.getInt(_kTimeoutSeconds) ?? timeoutPorDefecto.inSeconds;
    return Duration(seconds: segundos);
  }

  static Future<void> setTimeoutReloqueo(Duration d) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kTimeoutSeconds, d.inSeconds);
  }

  /// El momento en que la app sale de la vista, para [tocaBloquear].
  static int marcarSalida() => relojOverride();

  /// Si hay bloqueo y la app estuvo fuera el tiempo elegido en Ajustes.
  static Future<bool> tocaBloquear(int salida) async =>
      await bloqueoActivo() &&
      relojOverride() - salida >= (await timeoutReloqueo()).inMilliseconds;

  /// Verdadero solo si el SO soporta biometría/PIN de sistema Y hay al menos
  /// un método enrolado. `local_auth` no tiene implementación en Linux —
  /// cualquier llamada al plugin ahí lanzaría `MissingPluginException`, así
  /// que se descarta la plataforma antes de tocarlo (mismo patrón que
  /// `NotificationService._soportado`).
  static Future<bool> biometriaDisponible() async {
    if (!kIsWeb && Platform.isLinux) return false;
    try {
      final soportado = await _localAuth.isDeviceSupported();
      final puedeChequear = await _localAuth.canCheckBiometrics;
      return soportado && puedeChequear;
    } catch (_) {
      return false;
    }
  }

  /// `biometricOnly: false` deja que el usuario caiga al PIN/patrón del
  /// SISTEMA operativo si falla la huella/rostro — es una segunda capa
  /// además del PIN propio de Valtiq, no un reemplazo.
  static Future<bool> autenticarConBiometria() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Confirma tu identidad para abrir Valtiq',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  /// Activa el bloqueo con un PIN nuevo. Deja `usaBiometria`/timeout en sus
  /// valores por defecto si todavía no existían (primera activación).
  static Future<void> activarConPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = _generarSalt();
    await _guardarHash(prefs, salt, await _hashPin(pin, salt));
    await prefs.setInt(_kPinLargo, pin.length);
    await olvidarFallos();
    await prefs.setBool(_kEnabled, true);
    if (!prefs.containsKey(_kTimeoutSeconds)) {
      await prefs.setInt(_kTimeoutSeconds, timeoutPorDefecto.inSeconds);
    }
    if (!prefs.containsKey(_kUseBiometric)) {
      await prefs.setBool(_kUseBiometric, true);
    }
  }

  static Future<void> desactivar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinHash);
    await prefs.remove(_kPinSalt);
    await prefs.remove(_kPinLargo);
    await prefs.remove(_kLecturasFallidas);
    await prefs.setBool(_kEnabled, false);
    await olvidarFallos();
    if (!usaAlmacenSeguroOverride()) return;
    try {
      await _almacenSeguro.delete(key: _kPinSeguro);
    } catch (e) {
      // Sin bloqueo activo ese hash ya no se usa.
      debugPrint('AppLockService: no se pudo borrar el hash del PIN: $e');
    }
  }

  /// Mientras haya que esperar por fallos anteriores (ver [esperaRestante])
  /// devuelve falso sin revisar el PIN, aunque sea el correcto.
  static Future<bool> verificarPin(String pin) async {
    final guardado = await _leerHash();
    if (guardado == null || await esperaRestante() > Duration.zero) {
      return false;
    }
    // El fallo se anota antes de comparar: cerrar la app a mitad de la
    // revisión no regala intentos.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFallos, (prefs.getInt(_kFallos) ?? 0) + 1);
    await prefs.setInt(_kUltimoFallo, relojOverride());

    if (await _hashPin(pin, guardado.salt) != guardado.hash) return false;
    await olvidarFallos();
    // PINs creados antes de guardar el largo: se aprende en el primer
    // desbloqueo correcto, y desde ahí el teclado entra solo.
    if (!prefs.containsKey(_kPinLargo)) {
      await prefs.setInt(_kPinLargo, pin.length);
    }
    return true;
  }

  /// Revisa el PIN y devuelve el mensaje de error para mostrar, o `null` si
  /// es correcto.
  static Future<String?> errorDePin(String pin) async {
    try {
      if (await verificarPin(pin)) return null;
      final espera = await esperaRestante();
      if (espera == Duration.zero) return 'PIN incorrecto';
      final segundos = (espera.inMilliseconds / 1000).ceil();
      final tiempo = segundos < 60
          ? '$segundos ${segundos == 1 ? 'segundo' : 'segundos'}'
          : '${(segundos / 60).ceil()} min';
      return 'Demasiados intentos. Espera $tiempo.';
    } catch (e) {
      debugPrint('AppLockService: no se pudo leer el hash del PIN: $e');
      return 'No se pudo revisar el PIN. Cierra y abre Valtiq.';
    }
  }

  /// Cuánto falta para poder probar otro PIN.
  static Future<Duration> esperaRestante() async {
    final prefs = await SharedPreferences.getInstance();
    final fallos = prefs.getInt(_kFallos) ?? 0;
    if (fallos < _fallosLibres) return Duration.zero;
    final espera = _esperas[min(fallos - _fallosLibres, _esperas.length - 1)];
    final ahora = relojOverride();
    final ultimo = prefs.getInt(_kUltimoFallo) ?? ahora;
    // Si el dispositivo se reinició, el reloj volvió a cero: solo es seguro
    // que pasó el tiempo que lleva encendido.
    final pasado = ultimo <= ahora ? ahora - ultimo : ahora;
    final falta = espera - Duration(milliseconds: pasado);
    return falta.isNegative ? Duration.zero : falta;
  }

  static Future<void> olvidarFallos() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kFallos);
    await prefs.remove(_kUltimoFallo);
  }

  /// Pasa al almacén seguro el hash de un PIN creado cuando se guardaba en
  /// las preferencias. El PIN sigue siendo el mismo.
  static Future<void> protegerHash() async {
    final prefs = await SharedPreferences.getInstance();
    final hash = prefs.getString(_kPinHash);
    final salt = prefs.getString(_kPinSalt);
    if (hash == null || salt == null || !usaAlmacenSeguroOverride()) return;
    await _guardarHash(prefs, salt, hash);
  }

  /// Verdadero si el almacén seguro perdió el hash (Android puede borrarlo
  /// si su clave se daña) o si falla cada vez que se abre la pantalla de
  /// bloqueo: ningún PIN volvería a servir, y sin una salida la persona
  /// quedaría fuera de sus propios datos. Un fallo suelto no cuenta.
  static Future<bool> pinPerdido() async {
    if (!usaAlmacenSeguroOverride()) return false;
    final prefs = await SharedPreferences.getInstance();
    try {
      final perdido = await _leerHash() == null;
      await prefs.remove(_kLecturasFallidas);
      return perdido;
    } catch (e) {
      debugPrint('AppLockService: no se pudo leer el hash del PIN: $e');
      final seguidas = (prefs.getInt(_kLecturasFallidas) ?? 0) + 1;
      await prefs.setInt(_kLecturasFallidas, seguidas);
      return seguidas >= _lecturasHastaPerdido;
    }
  }

  /// Las preferencias van primero: si aún está ahí, no se ha podido mover.
  static Future<({String salt, String hash})?> _leerHash() async {
    final prefs = await SharedPreferences.getInstance();
    final hash = prefs.getString(_kPinHash);
    final salt = prefs.getString(_kPinSalt);
    if (hash != null && salt != null) return (salt: salt, hash: hash);
    if (!usaAlmacenSeguroOverride()) return null;

    // Al fallar, el plugin borra todo y responde un texto propio en vez de
    // un error: solo se acepta el formato esperado.
    final partes = (await _almacenSeguro.read(key: _kPinSeguro))?.split(':');
    if (partes == null || partes.length != 2) return null;
    return (salt: partes[0], hash: partes[1]);
  }

  /// Guarda en el almacén seguro y solo borra la copia de las preferencias
  /// después de releerlo. Si no se puede, queda en las preferencias: mejor
  /// menos protegido que un PIN que no abre.
  static Future<void> _guardarHash(
    SharedPreferences prefs,
    String salt,
    String hash,
  ) async {
    if (usaAlmacenSeguroOverride()) {
      try {
        final valor = '$salt:$hash';
        await _almacenSeguro.write(key: _kPinSeguro, value: valor);
        if (await _almacenSeguro.read(key: _kPinSeguro) == valor) {
          await prefs.remove(_kPinHash);
          await prefs.remove(_kPinSalt);
          return;
        }
      } catch (e) {
        debugPrint('AppLockService: almacén seguro no disponible: $e');
      }
    }
    await prefs.setString(_kPinSalt, salt);
    await prefs.setString(_kPinHash, hash);
  }

  /// Cuántos dígitos tiene el PIN guardado, para que el teclado entre solo
  /// al escribir el último. `null` si aún no se sabe (PIN de antes): ahí
  /// se muestra el botón de entrar.
  static Future<int?> largoPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kPinLargo);
  }

  static Future<void> cambiarPin(String pinNuevo) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = _generarSalt();
    await _guardarHash(prefs, salt, await _hashPin(pinNuevo, salt));
    await prefs.setInt(_kPinLargo, pinNuevo.length);
  }

  static String _generarSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  static Future<String> _hashPin(String pin, String saltBase64) {
    // `compute` corre el hash en un isolate aparte: 10.000 rondas de SHA-256
    // puro-Dart pueden tardar unos cientos de ms, suficiente para notarse
    // como traba de UI si corriera en el isolate principal de la pantalla
    // de bloqueo.
    return compute(_hashPinSync, (pin: pin, saltBase64: saltBase64));
  }
}

// Hash iterado (10.000 rondas de SHA-256 con salt aleatorio de 16 bytes) en
// vez de una librería PBKDF2 dedicada: con 10.000 combinaciones en un PIN de
// 4 números, ningún hash resiste por sí solo. Lo que protege es la espera
// entre fallos y, en el celular, el almacén seguro. Top-level (no método de instancia/estático con closure)
// porque `compute()` exige una función aislable sin estado capturado.
String _hashPinSync(({String pin, String saltBase64}) args) {
  final salt = base64Decode(args.saltBase64);
  var bytes = [...utf8.encode(args.pin), ...salt];
  for (var i = 0; i < 10000; i++) {
    bytes = sha256.convert(bytes).bytes;
  }
  return base64Encode(bytes);
}
