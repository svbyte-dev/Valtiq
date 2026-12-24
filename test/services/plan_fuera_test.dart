import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/backup_service.dart';
import 'package:valtiq/services/plan_pago_preferencias.dart';

import '../screens/deudas/deudas_pantallas_comun.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<Set<int>> fuera() async => (await PreferenciasPlan.leer()).excluidas;

  test('sacar y devolver una deuda', () async {
    await PreferenciasPlan.ponerFuera(5, fuera: true);
    await PreferenciasPlan.ponerFuera(2, fuera: true);
    expect(await fuera(), {2, 5});
    await PreferenciasPlan.ponerFuera(5, fuera: false);
    expect(await fuera(), {2});
    await PreferenciasPlan.ponerFuera(2, fuera: false);
    expect(await fuera(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(PreferenciasPlan.claveExcluidas), isFalse);
  });

  test('sacarla dos veces no la repite ni avisa dos veces', () async {
    var avisos = 0;
    void contar() => avisos++;
    PreferenciasPlan.cambiosFuera.addListener(contar);
    addTearDown(() => PreferenciasPlan.cambiosFuera.removeListener(contar));
    await PreferenciasPlan.ponerFuera(3, fuera: true);
    await PreferenciasPlan.ponerFuera(3, fuera: true);
    expect(await fuera(), {3});
    expect(avisos, 1);
  });

  test('datos dañados no rompen la lectura', () async {
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExcluidas: ['x', '4', ''],
    });
    expect(await fuera(), {4});
  });

  test('el respaldo lleva la lista y la restaura', () async {
    await PreferenciasPlan.ponerFuera(7, fuera: true);
    await PreferenciasPlan.ponerFuera(3, fuera: true);
    final json = (await PreferenciasPlan.leer()).toJson();
    expect(json['excluidas'], [3, 7]);

    SharedPreferences.setMockInitialValues({});
    await PreferenciasPlan.restaurar(json);
    expect(await fuera(), {3, 7});
  });

  test('sin deudas fuera, el respaldo no lleva la lista', () async {
    expect(
      (await PreferenciasPlan.leer()).toJson(),
      isNot(contains('excluidas')),
    );
  });

  test(
    'un respaldo de antes (sin lista) o sin plan devuelve todas al plan',
    () async {
      await PreferenciasPlan.ponerFuera(7, fuera: true);
      await PreferenciasPlan.restaurar({
        'estrategia': 'automatica',
        'extra': 0,
      });
      expect(await fuera(), isEmpty);

      await PreferenciasPlan.ponerFuera(7, fuera: true);
      await PreferenciasPlan.restaurar(null);
      expect(await fuera(), isEmpty);
    },
  );

  test(
    'un respaldo con valores raros en la lista toma solo los números',
    () async {
      await PreferenciasPlan.restaurar({
        'excluidas': [4, 'x', null, 9.0],
      });
      expect(await fuera(), {4, 9});
    },
  );

  group('con base de datos', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('al borrar una deuda se olvida; las demás siguen fuera', () async {
      final a = await insertarDeuda(db, nombre: 'A', cuota: 100000);
      final b = await insertarDeuda(db, nombre: 'B', cuota: 100000);
      await PreferenciasPlan.ponerFuera(a, fuera: true);
      await PreferenciasPlan.ponerFuera(b, fuera: true);
      await db.deudasDao.deleteDeudaConPagos(a);
      await PreferenciasPlan.olvidarBorradas(db);
      expect(await fuera(), {b});
    });

    test(
      'una deuda pagada sigue en la lista (si se reabre, sigue fuera)',
      () async {
        final a = await insertarDeuda(db, nombre: 'A', cuota: 100000);
        await PreferenciasPlan.ponerFuera(a, fuera: true);
        await db.deudasDao.marcarComoPagada(a, mesesAtras(0));
        await PreferenciasPlan.olvidarBorradas(db);
        expect(await fuera(), {a});
      },
    );

    test('lo del plan es null para una deuda fuera del plan', () async {
      final a = await insertarDeuda(db, nombre: 'A', cuota: 100000);
      final b = await insertarDeuda(db, nombre: 'B', cuota: 100000);
      expect(await PreferenciasPlan.pagoDelPlan(db, a), isNotNull);
      await PreferenciasPlan.ponerFuera(a, fuera: true);
      expect(await PreferenciasPlan.pagoDelPlan(db, a), isNull);
      expect(await PreferenciasPlan.pagoDelPlan(db, b), isNotNull);
    });

    test('el extra va solo a las deudas del plan', () async {
      final a = await insertarDeuda(
        db,
        nombre: 'A',
        monto: 300000,
        cuota: 100000,
      );
      final b = await insertarDeuda(
        db,
        nombre: 'B',
        monto: 5000000,
        cuota: 100000,
      );
      await PreferenciasPlan.guardarExtra(50000);
      await PreferenciasPlan.guardarEstrategia(null);
      // Con las dos, el extra va a una sola; sacando A, el extra va a B.
      await PreferenciasPlan.ponerFuera(a, fuera: true);
      expect(await PreferenciasPlan.pagoDelPlan(db, b), 150000);
    });

    test('Exportar e Importar conservan la lista', () async {
      PackageInfo.setMockInitialValues(
        appName: 'Valtiq',
        packageName: 'com.valtiq.valtiq',
        version: '1.9.1',
        buildNumber: '11',
        buildSignature: '',
      );
      final a = await insertarDeuda(db, nombre: 'Hipoteca', cuota: 100000);
      await insertarDeuda(db, nombre: 'Tarjeta', cuota: 100000);
      await PreferenciasPlan.ponerFuera(a, fuera: true);
      final respaldo = await BackupService(db).exportarDatos();
      expect((respaldo['planPago'] as Map)['excluidas'], [a]);

      SharedPreferences.setMockInitialValues({});
      await BackupService(db).importarDatos(respaldo);
      expect(await fuera(), {a});
    });
  });
}
