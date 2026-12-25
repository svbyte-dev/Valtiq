import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database.dart';
import 'backup_service.dart';

/// Dónde se guardan las copias automáticas.
abstract class AlmacenRespaldos {
  /// Carpeta, tal como la ve el usuario.
  String get ubicacion;

  /// Crea o reemplaza el archivo. Falso si falta el permiso de
  /// almacenamiento.
  Future<bool> guardar(String nombre, Uint8List datos);

  Future<List<String>> listar();

  /// Null si el archivo no existe o no se puede leer.
  Future<Uint8List?> leer(String nombre);

  Future<void> borrar(String nombre);

  /// Falso solo si se sabe que no hay copias de antes.
  Future<bool> puedeHaberCopias();
}

/// Permiso de almacenamiento, que solo se usa en Android 6 a 9.
enum PermisoAlmacen { concedido, pedir, bloqueado }

/// Cómo terminó la pantalla para dar acceso a Documents/Valtiq (Android 10+).
enum AccesoCarpeta { concedido, cancelado, otraCarpeta }

/// Android: Documents/Valtiq por el canal de `RespaldosPublicos.kt`.
class AlmacenAndroid implements AlmacenRespaldos {
  static const _canal = MethodChannel('valtiq/respaldos');

  @override
  String get ubicacion => 'Documents/Valtiq';

  @override
  Future<bool> guardar(String nombre, Uint8List datos) async =>
      await _canal.invokeMethod<bool>('guardar', {
        'nombre': nombre,
        'datos': datos,
      }) ??
      false;

  @override
  Future<List<String>> listar() async =>
      await _canal.invokeListMethod<String>('listar') ?? const [];

  @override
  Future<Uint8List?> leer(String nombre) =>
      _canal.invokeMethod<Uint8List>('leer', {'nombre': nombre});

  @override
  Future<void> borrar(String nombre) =>
      _canal.invokeMethod('borrar', {'nombre': nombre});

  @override
  Future<bool> puedeHaberCopias() async =>
      await _canal.invokeMethod<bool>('puedeHaberCopias') ?? true;

  /// Android 10+: las copias de antes solo se leen si el usuario da acceso
  /// a la carpeta.
  Future<bool> necesitaCarpeta() async =>
      await _canal.invokeMethod<bool>('necesitaCarpeta') ?? false;

  /// Abre la pantalla del sistema para dar acceso a la carpeta.
  Future<AccesoCarpeta> pedirCarpeta() async =>
      AccesoCarpeta.values.byName(await _canal.invokeMethod('pedirCarpeta'));

  Future<PermisoAlmacen> permiso() async =>
      PermisoAlmacen.values.byName(await _canal.invokeMethod('permiso'));

  /// Muestra el permiso del sistema y devuelve cómo quedó.
  Future<PermisoAlmacen> pedirPermiso() async =>
      PermisoAlmacen.values.byName(await _canal.invokeMethod('pedirPermiso'));

  /// Ajustes de Valtiq en Android, para dar un permiso ya negado.
  Future<void> abrirAjustes() => _canal.invokeMethod('abrirAjustes');

  /// Pantalla "Guardar en" del sistema para exportar [datos]. Falso si se
  /// cancela.
  Future<bool> exportar(String nombre, Uint8List datos) async =>
      await _canal.invokeMethod<bool>('exportar', {
        'nombre': nombre,
        'datos': datos,
      }) ??
      false;

  /// Selector de archivos del sistema, abierto en la carpeta de las copias.
  /// Null si se cancela.
  Future<Uint8List?> elegirCopia() =>
      _canal.invokeMethod<Uint8List>('elegirCopia');
}

/// Linux y Windows: carpeta Valtiq dentro de la carpeta de documentos del
/// usuario.
class AlmacenCarpeta implements AlmacenRespaldos {
  AlmacenCarpeta(this.carpeta);

  final Directory carpeta;

  static Future<AlmacenCarpeta> enDocumentos() async {
    final documentos = await getApplicationDocumentsDirectory();
    return AlmacenCarpeta(Directory(p.join(documentos.path, 'Valtiq')));
  }

  @override
  String get ubicacion => carpeta.path;

  @override
  Future<bool> guardar(String nombre, Uint8List datos) async {
    await carpeta.create(recursive: true);
    // Se escribe aparte y se renombra: un corte a mitad no deja el respaldo
    // del día a medias.
    final temporal = File(p.join(carpeta.path, '$nombre.tmp'));
    await temporal.writeAsBytes(datos, flush: true);
    await temporal.rename(p.join(carpeta.path, nombre));
    return true;
  }

  @override
  Future<List<String>> listar() async {
    if (!await carpeta.exists()) return const [];
    return [
      await for (final e in carpeta.list())
        if (e is File) p.basename(e.path),
    ];
  }

  @override
  Future<Uint8List?> leer(String nombre) async {
    final archivo = File(p.join(carpeta.path, nombre));
    return await archivo.exists() ? archivo.readAsBytes() : null;
  }

  @override
  Future<void> borrar(String nombre) async {
    final archivo = File(p.join(carpeta.path, nombre));
    if (await archivo.exists()) await archivo.delete();
  }

  @override
  Future<bool> puedeHaberCopias() async =>
      (await listar()).any(RespaldoAutomatico.esCopia);
}

enum ResultadoRespaldo { guardado, sinCambios, sinDatos, sinPermiso, error }

/// Copia automática de los datos, sin que el usuario haga nada: un archivo
/// por día (`valtiq_auto_AAAA-MM-DD.json`, el del día se reemplaza en cada
/// cambio) y se conservan los [maxCopias] más recientes. Mismo formato que
/// "Exportar datos", así que se recupera con "Importar datos".
class RespaldoAutomatico {
  RespaldoAutomatico(this.db, this.almacen, {DateTime Function()? ahora})
    : _ahora = ahora ?? DateTime.now;

  final AppDatabase db;
  final AlmacenRespaldos almacen;
  final DateTime Function() _ahora;

  static const maxCopias = 10;
  static const prefijo = 'valtiq_auto_';
  static const _kHuella = 'valtiq_respaldo_auto_huella';
  static const kUltimo = 'valtiq_respaldo_auto_ultimo';

  /// Si la persona ya respondió si recupera las copias (o no hace falta
  /// preguntarle).
  static const kRecuperarOfrecido = 'valtiq_recuperar_ofrecido';

  /// Tablas que cuentan como "datos del usuario". Las categorías no: la app
  /// trae las de fábrica desde el primer día.
  static const _tablasDeUsuario = [
    'deudas',
    'pagosDeuda',
    'prestamos',
    'pagosRecibidos',
    'ingresos',
    'gastosFijos',
    'gastosVariables',
    'recordatorios',
    'presupuestosCategorias',
  ];

  static bool _hayDatosDeUsuario(Map<String, dynamic> tablas) =>
      _tablasDeUsuario.any((t) => (tablas[t] as List).isNotEmpty);

  /// Si la base tiene datos del usuario. Corre en otro isolate.
  static Future<bool> baseTieneDatos(AppDatabase db) => db.computeWithDatabase(
    connect: AppDatabase.new,
    computation: (otra) async =>
        _hayDatosDeUsuario(await BackupService(otra).exportarTablas()),
  );

  /// Lee las tablas, arma el archivo y calcula su huella en otro isolate:
  /// con muchos datos, hacerlo en el principal trabaría la pantalla. Null si
  /// la base no tiene datos del usuario; `archivo` es null si la huella es
  /// igual a [huellaAnterior].
  static Future<({String huella, Uint8List? archivo})?> _preparar(
    AppDatabase db,
    Map<String, dynamic> ajustes,
    String? huellaAnterior,
  ) => db.computeWithDatabase(
    connect: AppDatabase.new,
    computation: (otra) async {
      final tablas = await BackupService(otra).exportarTablas();
      if (!_hayDatosDeUsuario(tablas)) return null;
      final respaldo = {...ajustes, 'datos': tablas};
      final sinFecha = Map.of(respaldo)..remove('exportadoEn');
      final huella = sha256
          .convert(utf8.encode(jsonEncode(sinFecha)))
          .toString();
      return (
        huella: huella,
        archivo: huella == huellaAnterior
            ? null
            : utf8.encode(jsonEncode(respaldo)),
      );
    },
  );

  Future<ResultadoRespaldo> respaldar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final copia = await _preparar(
        db,
        await BackupService(db).exportarAjustes(),
        prefs.getString(_kHuella),
      );
      // Con la base vacía no se escribe nada: tras un "Borrar datos" la
      // copia del día se reemplazaría por una vacía.
      if (copia == null) return ResultadoRespaldo.sinDatos;
      final archivo = copia.archivo;
      if (archivo == null) return ResultadoRespaldo.sinCambios;

      final hoy = _ahora();
      final ok = await almacen.guardar(nombreDelDia(hoy), archivo);
      if (!ok) return ResultadoRespaldo.sinPermiso;
      await prefs.setString(_kHuella, copia.huella);
      await prefs.setString(kUltimo, hoy.toIso8601String());

      try {
        await _podar(hoy);
      } catch (e) {
        // La copia nueva ya quedó: no poder borrar una vieja no es un fallo.
        debugPrint('RespaldoAutomatico: no se pudo borrar una vieja: $e');
      }
      return ResultadoRespaldo.guardado;
    } catch (e) {
      debugPrint('RespaldoAutomatico: no se pudo guardar: $e');
      return ResultadoRespaldo.error;
    }
  }

  // Android agrega " (1)" si el nombre ya existe (copias de una instalación
  // anterior que esta no puede reemplazar).
  static final _patronCopia = RegExp(
    r'^valtiq_auto_(\d{4}-\d{2}-\d{2})( \(\d+\))?\.json$',
  );

  static bool esCopia(String nombre) => _patronCopia.hasMatch(nombre);

  /// La copia más reciente que se pueda leer como respaldo, o null si no
  /// hay ninguna. Si la del último día está dañada, prueba con la anterior.
  /// Entre varias del mismo día, gana la exportada más tarde.
  static Future<({String nombre, Map<String, dynamic> respaldo})?>
  copiaMasReciente(AlmacenRespaldos almacen) async {
    final porDia = <String, List<String>>{};
    for (final nombre in await almacen.listar()) {
      final dia = _patronCopia.firstMatch(nombre)?.group(1);
      if (dia != null) (porDia[dia] ??= []).add(nombre);
    }
    for (final dia in porDia.keys.toList()..sort((a, b) => b.compareTo(a))) {
      ({String nombre, Map<String, dynamic> respaldo})? mejor;
      for (final nombre in porDia[dia]!) {
        final respaldo = await _leerRespaldo(almacen, nombre);
        if (respaldo == null) continue;
        final exportado = '${respaldo['exportadoEn'] ?? ''}';
        if (mejor == null ||
            exportado.compareTo('${mejor.respaldo['exportadoEn'] ?? ''}') > 0) {
          mejor = (nombre: nombre, respaldo: respaldo);
        }
      }
      if (mejor != null) return mejor;
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _leerRespaldo(
    AlmacenRespaldos almacen,
    String nombre,
  ) async {
    try {
      final bytes = await almacen.leer(nombre);
      if (bytes == null) return null;
      // Con muchos datos, decodificar en el isolate principal trabaría la
      // pantalla.
      final json = await Isolate.run(() => jsonDecode(utf8.decode(bytes)));
      if (json is Map<String, dynamic> && json['datos'] is Map) return json;
    } catch (e) {
      debugPrint('RespaldoAutomatico: $nombre no se pudo leer: $e');
    }
    return null;
  }

  static String nombreDelDia(DateTime dia) {
    final y = dia.year.toString().padLeft(4, '0');
    final m = dia.month.toString().padLeft(2, '0');
    final d = dia.day.toString().padLeft(2, '0');
    return '$prefijo$y-$m-$d.json';
  }

  // El nombre lleva la fecha en formato AAAA-MM-DD: el orden alfabético es
  // el cronológico. Las de [hoy] no se borran nunca: con el reloj atrasado,
  // la recién guardada saldría de primera entre las viejas.
  Future<void> _podar(DateTime hoy) async {
    final copias = (await almacen.listar()).where(esCopia).toList()..sort();
    if (copias.length <= maxCopias) return;
    final deHoy = p.withoutExtension(nombreDelDia(hoy));
    final viejas = copias.where((nombre) => !nombre.startsWith(deHoy));
    for (final vieja in viejas.take(copias.length - maxCopias)) {
      await almacen.borrar(vieja);
    }
  }

  Future<void> borrarCopias() async {
    for (final nombre in (await almacen.listar()).where(esCopia)) {
      await almacen.borrar(nombre);
    }
  }

  static AlmacenRespaldos? _almacen;
  static RespaldoAutomatico? _activo;
  static StreamSubscription<void>? _subCambios;
  static Timer? _espera;
  static Future<void>? _enCurso;
  static bool _pendiente = false;

  /// Último resultado, para la pantalla de Copia de seguridad.
  static final ultimoResultado = ValueNotifier<ResultadoRespaldo?>(null);

  /// Carpeta de las copias, o null si esta plataforma no las hace.
  static String? get ubicacion => _almacen?.ubicacion;

  /// Dónde van las copias, o null si esta plataforma no las hace.
  static AlmacenRespaldos? get almacenActivo => _almacen;

  /// Usa [almacen] sin arrancar el respaldo.
  @visibleForTesting
  static set almacenDePrueba(AlmacenRespaldos? almacen) => _almacen = almacen;

  static final _listo = Completer<void>();

  /// Se completa cuando ya se sabe dónde van las copias. Nunca, si esta
  /// plataforma no las hace.
  static Future<void> get listo => _listo.future;

  /// Respalda después de cada cambio en la base y, si [alAbrir], también al
  /// arrancar (cubre lo que no alcanzó a guardarse la vez anterior).
  static Future<void> iniciar(AppDatabase db, {bool alAbrir = true}) async {
    if (_subCambios != null) return;
    if (Platform.isAndroid) {
      _almacen = AlmacenAndroid();
    } else if (Platform.isLinux || Platform.isWindows) {
      _almacen = await AlmacenCarpeta.enDocumentos();
    } else {
      return;
    }
    _activo = RespaldoAutomatico(db, _almacen!);
    _listo.complete();
    _subCambios = db.tableUpdates().listen((_) => programar());
    // Si la app pasa a segundo plano durante la espera (o la cierran), se
    // guarda en ese momento. Al volver se reintenta si faltaba el permiso:
    // pudo darse desde los ajustes de Android.
    AppLifecycleListener(
      onHide: () {
        if (_espera?.isActive ?? false) unawaited(ahora());
      },
      onResume: () {
        if (ultimoResultado.value == ResultadoRespaldo.sinPermiso) {
          unawaited(ahora());
        }
      },
    );
    if (alAbrir) await ahora();
  }

  /// Respalda en 2 s. Se espera a que termine una tanda de cambios (un
  /// formulario guarda varias filas seguidas, el extra se escribe tecla por
  /// tecla) para escribir una sola vez. Lo usan también los ajustes que
  /// viajan en la copia y no están en la base.
  static void programar() {
    if (_activo == null) return;
    _espera?.cancel();
    _espera = Timer(const Duration(seconds: 2), () => unawaited(ahora()));
  }

  /// Borra las copias automáticas. Antes espera a que termine un guardado en
  /// curso, para que no deje una copia nueva después.
  static Future<void> borrarTodasLasCopias() async {
    _espera?.cancel();
    await _enCurso;
    await _activo?.borrarCopias();
  }

  /// Respalda ya, sin esperar. Si otro respaldo está en curso, se repite
  /// una vez al terminar para no quedar con datos viejos; en los dos casos
  /// el Future se completa cuando todo terminó.
  static Future<void> ahora() {
    _espera?.cancel();
    final activo = _activo;
    if (activo == null) return Future.value();
    final enCurso = _enCurso;
    if (enCurso != null) {
      _pendiente = true;
      return enCurso;
    }
    return _enCurso = () async {
      try {
        do {
          _pendiente = false;
          final resultado = await activo.respaldar();
          if (resultado != ResultadoRespaldo.sinCambios) {
            ultimoResultado.value = resultado;
          }
        } while (_pendiente);
      } finally {
        _enCurso = null;
      }
    }();
  }
}
