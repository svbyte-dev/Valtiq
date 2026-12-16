import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/deudas_calculos.dart';
import 'package:valtiq/services/interes_calculator.dart';

import 'deudas_comun.dart';

PlanPago _simular(
  List<ResumenDeuda> rs,
  DateTime hoy, {
  int extra = 0,
  EstrategiaPago e = EstrategiaPago.avalancha,
  bool sugerencias = true,
}) => PlanPago.simular(
  deudas: rs,
  estrategia: e,
  extraMensual: extra,
  hoy: hoy,
  conSugerencias: sugerencias,
);

int _cumplidos(PlanPago p) => p.orden
    .where(
      (x) =>
          x.mesLimite != null &&
          x.mesLimite! >= 0 &&
          x.meses != null &&
          x.meses! <= x.mesLimite!,
    )
    .length;

/// Entre 2 y 5 deudas al azar, calculadas a [hoy].
List<ResumenDeuda> _azar(math.Random rnd, DateTime hoy) {
  final n = 2 + rnd.nextInt(4);
  return [
    for (var i = 0; i < n; i++)
      ResumenDeuda.calcular(
        deudaPrueba(
          id: i + 1,
          monto: (3 + rnd.nextInt(60)) * 100000,
          tasa: rnd.nextBool() ? 0 : (1 + rnd.nextInt(60)) / 10,
          modalidad: rnd.nextBool() ? 'simple' : 'compuesto',
          amortizacion: rnd.nextBool() ? 'saldo_insoluto' : 'saldo_original',
          inicio: DateTime.utc(2026, 11 - rnd.nextInt(14), 1 + rnd.nextInt(27)),
          limite: rnd.nextInt(3) == 0
              ? null
              : DateTime.utc(2026, 12 + rnd.nextInt(24), 1 + rnd.nextInt(27)),
          diaPago: rnd.nextBool() ? 1 + rnd.nextInt(31) : null,
          cuota: (2 + rnd.nextInt(10)) * 50000,
        ),
        const [],
        hoy: hoy,
      ),
  ];
}

void main() {
  group('estrategias', () {
    test('Avalancha con 5 deudas no pierde una fecha límite cumplible', () {
      final hoy = DateTime(2026, 11, 22, 15);
      final ds = [
        deudaPrueba(
          id: 0,
          monto: 800000,
          tasa: 1.9,
          inicio: DateTime.utc(2027, 1, 19),
          modalidad: 'simple',
          amortizacion: 'saldo_insoluto',
          cuota: 80000,
          limite: DateTime.utc(2027, 3, 27),
        ),
        deudaPrueba(
          id: 1,
          monto: 5000000,
          tasa: 8,
          inicio: DateTime.utc(2026, 9, 13),
          modalidad: 'simple',
          amortizacion: 'saldo_original',
          cuota: 1250000,
        ),
        deudaPrueba(
          id: 2,
          monto: 800000,
          tasa: 3,
          inicio: DateTime.utc(2025, 10, 5),
          modalidad: 'compuesto',
          amortizacion: 'saldo_original',
          cuota: 56000,
          diaPago: 21,
        ),
        deudaPrueba(
          id: 3,
          monto: 5000000,
          tasa: 3,
          inicio: DateTime.utc(2026, 2, 11),
          modalidad: 'simple',
          amortizacion: 'saldo_insoluto',
          cuota: 750000,
          diaPago: 1,
        ),
        deudaPrueba(
          id: 4,
          monto: 300000,
          tasa: 0,
          inicio: DateTime.utc(2026, 9, 24),
          modalidad: 'simple',
          amortizacion: 'saldo_insoluto',
          cuota: 21000,
          diaPago: 5,
        ),
      ];
      final plan = PlanPago.simular(
        deudas: [
          for (final d in ds)
            ResumenDeuda.calcular(d, const <AbonoInteres>[], hoy: hoy),
        ],
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 200000,
        hoy: hoy,
      );
      final paso = plan.orden.firstWhere((p) => p.resumen.deuda.id == 0);
      expect(paso.tarde, isFalse);
    });

    test('la deuda vencida va primero y las cuotas no cambian', () {
      final hoy = DateTime(2026, 11, 23, 15);
      final rs = [
        for (final d in [
          deudaPrueba(
            id: 1,
            monto: 2000000,
            tasa: 5,
            inicio: DateTime.utc(2026, 10, 1),
            modalidad: 'simple',
            amortizacion: 'saldo_insoluto',
            cuota: 150000,
          ),
          deudaPrueba(
            id: 2,
            monto: 300000,
            tasa: 0,
            inicio: DateTime.utc(2026, 10, 1),
            modalidad: 'simple',
            amortizacion: 'saldo_original',
            cuota: 20000,
            limite: DateTime.utc(2026, 11, 10),
          ),
          deudaPrueba(
            id: 3,
            monto: 300000,
            tasa: 0,
            inicio: DateTime.utc(2026, 10, 1),
            modalidad: 'simple',
            amortizacion: 'saldo_original',
            cuota: 20000,
            limite: DateTime.utc(2027, 1, 20),
          ),
        ])
          ResumenDeuda.calcular(d, const <AbonoInteres>[], hoy: hoy),
      ];
      final plan = PlanPago.simular(
        deudas: rs,
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 0,
        hoy: hoy,
      );
      expect([for (final p in plan.orden) p.resumen.deuda.id], [2, 3, 1]);
      expect(plan.presupuestoMensual, 190000);
      final vencida = plan.orden.first;
      expect(vencida.pagoEsteMes, 20000);
    });

    test('Automática prefiere la que cumple más fechas límite', () {
      final hoy = DateTime(2026, 11, 23, 15);
      final r = ResumenDeuda.calcular(
        deudaPrueba(
          id: 1,
          monto: 300000,
          tasa: 0,
          inicio: DateTime.utc(2026, 10, 1),
          modalidad: 'simple',
          amortizacion: 'saldo_original',
          cuota: 20000,
        ),
        const <AbonoInteres>[],
        hoy: hoy,
      );
      PlanPago plan(EstrategiaPago e, int intereses, int fin) => PlanPago(
        estrategia: e,
        presupuestoMensual: 20000,
        meses: 10,
        fechaLibre: DateTime(2027, 9),
        interesesTotales: intereses,
        orden: [
          PasoPlan(
            resumen: r,
            meses: fin,
            fecha: DateTime(2027, 1 + fin),
            mesLimite: 5,
          ),
        ],
        soloMinimos: const SoloMinimos(meses: 10, interesesTotales: 0),
      );
      expect(
        PlanPago.recomendar(
          plan(EstrategiaPago.avalancha, 900000, 8),
          plan(EstrategiaPago.bolaDeNieve, 920000, 4),
        ),
        EstrategiaPago.bolaDeNieve,
      );
    });

    test('con 5 deudas encuentra un orden que termina', () {
      final hoy = DateTime(2026, 11, 22, 15);
      final rs = resumenes(hoy, [
        deudaPrueba(
          id: 0,
          monto: 1500000,
          tasa: 8,
          inicio: DateTime.utc(2026, 10, 12),
          diaPago: 21,
          cuota: 60000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 1,
          monto: 800000,
          tasa: 3,
          inicio: DateTime.utc(2026, 10, 22),
          diaPago: 30,
          cuota: 120000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 2,
          monto: 800000,
          tasa: 2.4,
          inicio: DateTime.utc(2026, 10, 16),
          diaPago: 5,
          cuota: 80000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 3,
          monto: 300000,
          tasa: 1.5,
          inicio: DateTime.utc(2026, 10, 14),
          diaPago: 1,
          cuota: 21000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 4,
          monto: 1500000,
          tasa: .9,
          inicio: DateTime.utc(2026, 6, 20),
          cuota: 60000,
          modalidad: 'compuesto',
        ),
      ]);
      final plan = PlanPago.simular(
        deudas: rs,
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 200000,
        hoy: hoy,
      );
      expect(plan.meses, isNotNull);
      expect(plan.meses, lessThanOrEqualTo(15));
    });

    group('lo que sobra va primero a las urgentes', () {
      final hoy = DateTime(2026, 11, 24);
      final rs = [
        for (final (d, ab) in [
          (
            deudaPrueba(
              id: 32,
              nombre: 'Sin Cuota',
              monto: 300000,
              amortizacion: 'saldo_original',
              inicio: DateTime.utc(2026, 11, 23),
              cuota: 50000,
            ),
            <AbonoInteres>[],
          ),
          (
            deudaPrueba(
              id: 33,
              nombre: 'Limite',
              monto: 600000,
              amortizacion: 'saldo_original',
              inicio: DateTime.utc(2026, 11, 23),
              cuota: 20000,
              limite: DateTime.utc(2027, 2, 28),
            ),
            <AbonoInteres>[],
          ),
          (
            deudaPrueba(
              id: 29,
              nombre: 'Amigo',
              monto: 100000,
              amortizacion: 'saldo_original',
              inicio: DateTime.utc(2026, 11, 12),
              diaPago: 30,
              cuota: 34000,
              limite: DateTime.utc(2027, 1, 31),
            ),
            <AbonoInteres>[],
          ),
          (
            deudaPrueba(
              id: 30,
              nombre: 'Banco',
              monto: 5000000,
              tasa: 1,
              inicio: DateTime.utc(2026, 10, 21),
              diaPago: 15,
              cuota: 250000,
              amortizacion: 'saldo_insoluto',
            ),
            <AbonoInteres>[],
          ),
          (
            deudaPrueba(
              id: 31,
              nombre: 'Tarjeta',
              monto: 2000000,
              tasa: 2.5,
              inicio: DateTime.utc(2026, 10, 21),
              diaPago: 25,
              cuota: 120000,
              amortizacion: 'saldo_insoluto',
            ),
            [abonoPrueba(2026, 11, 23, 120000)],
          ),
          (
            deudaPrueba(
              id: 34,
              nombre: 'Vencida',
              monto: 200000,
              amortizacion: 'saldo_original',
              inicio: DateTime.utc(2026, 10, 1),
              cuota: 50000,
              limite: DateTime.utc(2026, 11, 10),
            ),
            <AbonoInteres>[],
          ),
        ])
          ResumenDeuda.calcular(d, ab, hoy: hoy),
      ];

      for (final e in EstrategiaPago.values) {
        test('vencida, luego las de fecha cercana (${e.clave})', () {
          final p = _simular(rs, hoy, extra: 117000, e: e);
          expect(p.orden.take(3).map((o) => o.resumen.deuda.acreedorNombre), [
            'Vencida',
            'Amigo',
            'Limite',
          ]);
        });
      }

      test('una urgente que igual llega tarde no encarece mucho el plan', () {
        final hoy21 = DateTime(2026, 11, 21);
        final caso = [
          deudaPrueba(
            id: 1,
            monto: 5500000,
            modalidad: 'compuesto',
            inicio: DateTime.utc(2025, 10, 20),
            diaPago: 16,
            cuota: 150000,
            limite: DateTime.utc(2026, 12, 9),
            amortizacion: 'saldo_insoluto',
          ),
          deudaPrueba(
            id: 2,
            monto: 3666000,
            tasa: 5,
            inicio: DateTime.utc(2026, 3, 15),
            cuota: 450000,
            limite: DateTime.utc(2028, 1, 3),
            amortizacion: 'saldo_insoluto',
          ),
          deudaPrueba(
            id: 3,
            monto: 2000000,
            amortizacion: 'saldo_original',
            inicio: DateTime.utc(2026, 11, 9),
            cuota: 200000,
          ),
          deudaPrueba(
            id: 4,
            monto: 894511,
            tasa: 5.6,
            modalidad: 'compuesto',
            amortizacion: 'saldo_original',
            inicio: DateTime.utc(2026, 11, 6),
            cuota: 500000,
          ),
        ];
        final r = [
          for (final d in caso) ResumenDeuda.calcular(d, const [], hoy: hoy21),
        ];
        final sin = _simular(r, hoy21);
        final con = _simular(r, hoy21, extra: 50000);
        expect(con.interesesTotales, lessThanOrEqualTo(sin.interesesTotales));
      });
    });

    group('avalancha', () {
      final hoy = DateTime(2026, 11, 21);
      final a = deudaPrueba(
        id: 1,
        monto: 10000000,
        tasa: 4,
        inicio: DateTime.utc(2026, 8, 23),
        cuota: 800000,
      );
      final b = deudaPrueba(
        id: 2,
        monto: 10000000,
        tasa: 4,
        inicio: DateTime.utc(2026, 8, 23),
        cuota: 1000000,
      );
      PlanPago plan(List<Deuda> ds) => PlanPago.simular(
        deudas: [
          for (final d in ds) ResumenDeuda.calcular(d, const [], hoy: hoy),
        ],
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 200000,
        hoy: hoy,
      );

      test('elige el orden que menos interés cobra', () {
        // Sin día de pago se proyecta con el día en que empezaron (el 23): del
        // 21 al 23 corren $13.333 de interés en cada una.
        expect(plan([a, b]).interesesTotales, 11626667);
      });

      test('no depende del orden de la lista', () {
        final x = plan([a, b]);
        final y = plan([b, a]);
        expect(y.interesesTotales, x.interesesTotales);
        expect(
          y.orden.map((p) => p.resumen.deuda.id),
          x.orden.map((p) => p.resumen.deuda.id),
        );
      });

      test('con muchas deudas responde rápido y no empeora', () {
        final ds = [
          for (var i = 0; i < 12; i++)
            deudaPrueba(
              id: i + 1,
              monto: 1000000 + i * 300000,
              tasa: 1 + (i % 5) * 0.7,
              amortizacion: i.isEven ? 'saldo_original' : 'saldo_insoluto',
              inicio: DateTime.utc(2026, 8, 23),
              cuota: 90000 + i * 15000,
            ),
        ];
        final rs = [
          for (final d in ds) ResumenDeuda.calcular(d, const [], hoy: hoy),
        ];
        final reloj = Stopwatch()..start();
        final av = PlanPago.simular(
          deudas: rs,
          estrategia: EstrategiaPago.avalancha,
          extraMensual: 100000,
          hoy: hoy,
        );
        expect(reloj.elapsedMilliseconds, lessThan(3000));
        final bola = PlanPago.simular(
          deudas: rs,
          estrategia: EstrategiaPago.bolaDeNieve,
          extraMensual: 100000,
          hoy: hoy,
        );
        expect(av.alcanza, isTrue);
        expect(av.interesesTotales, lessThanOrEqualTo(bola.interesesTotales));
      });
    });

    test('Avalancha cumple al menos tantas fechas como cualquier '
        'estrategia y, cumpliendo igual, no cobra más', () {
      final hoy = DateTime(2026, 11, 21);
      final rnd = math.Random(43);
      for (var c = 0; c < 300; c++) {
        final rs = _azar(rnd, hoy);
        final x = rnd.nextInt(5) * 100000;
        final av = _simular(
          rs,
          hoy,
          e: EstrategiaPago.avalancha,
          extra: x,
          sugerencias: false,
        );
        final bo = _simular(
          rs,
          hoy,
          e: EstrategiaPago.bolaDeNieve,
          extra: x,
          sugerencias: false,
        );
        if (!bo.alcanza) continue;
        expect(av.alcanza, isTrue, reason: 'caso $c');
        expect(
          _cumplidos(av),
          greaterThanOrEqualTo(_cumplidos(bo)),
          reason: 'caso $c',
        );
        if (_cumplidos(av) == _cumplidos(bo)) {
          expect(
            av.interesesTotales,
            lessThanOrEqualTo(bo.interesesTotales + 1),
            reason: 'caso $c',
          );
        }
      }
    });

    test('12 deudas con límite lejano no bloquean la pantalla', () {
      final hoy = DateTime(2026, 11, 21);
      final rs = [
        for (var i = 0; i < 12; i++)
          ResumenDeuda.calcular(
            deudaPrueba(
              id: i + 1,
              monto: 9000000 + i * 700000,
              tasa: 1 + (i % 6) * 0.4,
              modalidad: i % 3 == 0 ? 'compuesto' : 'simple',
              amortizacion: i.isEven ? 'saldo_insoluto' : 'saldo_original',
              inicio: DateTime.utc(2026, 8, 1),
              limite: DateTime.utc(2036, 1 + i, 20),
              diaPago: 5 + i,
              cuota: 95000 + i * 5000,
            ),
            const [],
            hoy: hoy,
          ),
      ];
      final reloj = Stopwatch()..start();
      PlanPago.elegir(deudas: rs, elegida: null, extraMensual: 0, hoy: hoy);
      // Con margen sobre lo medido, para no fallar en una máquina cargada.
      expect(reloj.elapsedMilliseconds, lessThan(1000));
    });
  });

  group('extra sugerido', () {
    test('con extra ya usado este mes y un límite este mes, el extra '
        'sugerido existe y cumple', () {
      final hoy = DateTime(2026, 11, 21);
      final b = ResumenDeuda.calcular(
        deudaPrueba(
          monto: 300000,
          cuota: 100000,
          inicio: DateTime.utc(2026, 10, 28),
          diaPago: 28,
          limite: DateTime.utc(2026, 11, 28),
        ),
        const [],
        hoy: hoy,
      );
      // "Seguir pagándolos" con una cuota de $500.000 que ya se pagó este mes.
      final plan = PlanPago.simular(
        deudas: [b],
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 500000,
        extraDiferido: 500000,
        hoy: hoy,
      );
      expect(plan.fechasIncumplidas, 1);
      final s = plan.paraLimites;
      expect(s, isNotNull);
      final con = PlanPago.simular(
        deudas: [b],
        estrategia: EstrategiaPago.avalancha,
        extraMensual: s!.extra,
        extraDiferido: 500000,
        hoy: hoy,
      );
      expect(con.fechasIncumplidas, 0);
    });

    test('con 5 a 7 deudas: el extra sugerido cumple, con 1.000 menos no, y '
        'más extra solo atrasa o encarece por una fecha o una urgente', () {
      final hoy = DateTime(2026, 11, 22, 15);
      final azar = math.Random(44);
      for (var caso = 0; caso < 40; caso++) {
        final n = 5 + caso % 3;
        final rs = resumenes(hoy, [
          for (var i = 0; i < n; i++)
            deudaPrueba(
              id: i,
              monto: (azar.nextInt(30) + 2) * 100000,
              tasa: [0.9, 1.5, 3.0, 5.0, 8.0][azar.nextInt(5)],
              inicio: DateTime.utc(
                2026,
                11 - azar.nextInt(8),
                1 + azar.nextInt(27),
              ),
              diaPago: azar.nextBool() ? 1 + azar.nextInt(30) : null,
              cuota: (azar.nextInt(9) + 2) * 10000,
              modalidad: azar.nextBool() ? 'simple' : 'compuesto',
              amortizacion: azar.nextBool()
                  ? 'saldo_original'
                  : 'saldo_insoluto',
              limite: azar.nextInt(3) == 0
                  ? DateTime.utc(
                      2027 + azar.nextInt(3),
                      1 + azar.nextInt(12),
                      15,
                    )
                  : null,
            ),
        ]);
        PlanPago con(int x) => PlanPago.simular(
          deudas: rs,
          estrategia: EstrategiaPago.avalancha,
          extraMensual: x,
          hoy: hoy,
        );
        final base = con(0);
        final t = base.paraTerminar;
        if (t != null) {
          expect(con(t.extra).alcanza, isTrue, reason: 'caso $caso');
          if (t.extra > 1000) {
            expect(con(t.extra - 1000).alcanza, isFalse, reason: 'caso $caso');
          }
        }
        final l = base.paraLimites;
        if (l != null) {
          final p = con(l.extra);
          expect(p.alcanza && p.tarde.isEmpty, isTrue, reason: 'caso $caso');
          if (l.extra > 1000) {
            final menos = con(l.extra - 1000);
            expect(menos.alcanza && menos.tarde.isEmpty, isFalse);
          }
        }
        PlanPago? previo;
        for (final x in [0, 50000, 100000, 200000, 400000, 800000]) {
          final p = con(x);
          // Cumplir una fecha más puede alargar el plan: eso es a propósito.
          if (previo != null &&
              previo.alcanza &&
              p.tarde.length >= previo.tarde.length &&
              !urgenteAntes(p, previo)) {
            expect(p.alcanza, isTrue, reason: 'caso $caso x=$x');
            expect(p.meses!, lessThanOrEqualTo(previo.meses!));
            expect(
              p.interesesTotales,
              lessThanOrEqualTo(previo.interesesTotales + 1),
              reason: 'caso $caso x=$x',
            );
          }
          previo = p;
        }
      }
    });

    test('un orden que termina con menos extra no se pierde', () {
      final hoy = DateTime(2026, 11, 22, 15);
      final rs = resumenes(hoy, [
        deudaPrueba(
          id: 0,
          monto: 1500000,
          tasa: 8,
          inicio: DateTime.utc(2026, 9, 14),
          diaPago: 15,
          cuota: 105000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 1,
          monto: 300000,
          tasa: 1.9,
          inicio: DateTime.utc(2026, 11, 19),
          diaPago: 5,
          cuota: 30000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 2,
          monto: 5000000,
          tasa: 1.5,
          inicio: DateTime.utc(2026, 11, 16),
          diaPago: 5,
          cuota: 350000,
          modalidad: 'simple',
        ),
        deudaPrueba(
          id: 3,
          monto: 300000,
          tasa: 0,
          inicio: DateTime.utc(2026, 12, 21),
          diaPago: 1,
          cuota: 21000,
          modalidad: 'compuesto',
        ),
        deudaPrueba(
          id: 4,
          monto: 800000,
          tasa: 0,
          inicio: DateTime.utc(2026, 10, 15),
          diaPago: 31,
          cuota: 200000,
          modalidad: 'simple',
        ),
      ]);
      PlanPago con(int x) => PlanPago.simular(
        deudas: rs,
        estrategia: EstrategiaPago.avalancha,
        extraMensual: x,
        hoy: hoy,
      );
      expect(con(50000).meses, 20);
      final sugerido = con(0).paraTerminar!.extra;
      expect(sugerido, 41000);
      expect(con(sugerido).alcanza, isTrue);
      expect(con(sugerido - 1000).alcanza, isFalse);
    });

    test('el extra que solo sirve pagando este mes lo dice', () {
      final hoy = DateTime(2026, 11, 22, 15);
      final rs = resumenes(hoy, [
        deudaPrueba(
          id: 1,
          monto: 1000000,
          tasa: 5,
          inicio: DateTime.utc(2026, 11, 22),
          cuota: 10000,
          modalidad: 'simple',
          amortizacion: 'saldo_insoluto',
        ),
      ]);
      final s = PlanPago.simular(
        deudas: rs,
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 0,
        hoy: hoy,
      ).paraTerminar!;
      expect(s.extra, 39000);
      expect(s.soloDesdeEsteMes, isTrue);
      final desdeElOtro = PlanPago.simular(
        deudas: rs,
        estrategia: EstrategiaPago.avalancha,
        extraMensual: s.extra,
        extraDiferido: s.extra,
        hoy: hoy,
      );
      expect(desdeElOtro.alcanza, isFalse);
    });

    test('en Automática el extra sugerido cumple y promete la fecha real', () {
      final rnd = math.Random(5);
      var revisados = 0;
      for (var c = 0; c < 250; c++) {
        final hoy = DateTime(2026, 11, 1 + rnd.nextInt(28));
        final rs = [
          for (var i = 0; i < 2 + rnd.nextInt(4); i++)
            ResumenDeuda.calcular(
              deudaPrueba(
                id: i + 1,
                monto: [300000, 1500000, 5000000][rnd.nextInt(3)],
                tasa: [0.0, 1.5, 3.0, 4.5][rnd.nextInt(4)],
                modalidad: rnd.nextBool() ? 'simple' : 'compuesto',
                amortizacion: rnd.nextBool()
                    ? 'saldo_insoluto'
                    : 'saldo_original',
                inicio: DateTime.utc(
                  2026,
                  1 + rnd.nextInt(10),
                  1 + rnd.nextInt(28),
                ),
                diaPago: rnd.nextInt(3) == 0 ? null : 1 + rnd.nextInt(31),
                cuota: (20 + rnd.nextInt(300)) * 1000,
                limite: rnd.nextInt(3) == 0
                    ? DateTime.utc(2027, 1 + rnd.nextInt(24), 15)
                    : null,
              ),
              const [],
              hoy: hoy,
            ),
        ];
        final p = PlanPago.elegir(
          deudas: rs,
          elegida: null,
          extraMensual: 0,
          hoy: hoy,
        ).plan;
        for (final (s, limites) in [
          (p.paraTerminar, false),
          (p.paraLimites, true),
        ]) {
          if (s == null) continue;
          revisados++;
          final con = PlanPago.elegir(
            deudas: rs,
            elegida: null,
            extraMensual: s.extra,
            hoy: hoy,
            conSugerencias: false,
          ).plan;
          expect(con.alcanza, isTrue, reason: 'caso $c');
          if (limites) expect(con.fechasIncumplidas, 0, reason: 'caso $c');
          expect(con.fechaLibre, s.fechaLibre, reason: 'caso $c');
        }
      }
      expect(revisados, greaterThan(20));
    });

    test(
      'con dos deudas compuestas y un límite, aplicar el extra sugerido lo cumple',
      () {
        final hoy = DateTime(2026, 11, 21);
        final rs = [
          ResumenDeuda.calcular(
            deudaPrueba(
              id: 1,
              monto: 5000000,
              tasa: 8,
              modalidad: 'compuesto',
              inicio: DateTime.utc(2026, 11, 9),
              diaPago: 15,
              cuota: 200000,
            ),
            const [],
            hoy: hoy,
          ),
          ResumenDeuda.calcular(
            deudaPrueba(
              id: 2,
              monto: 3000000,
              tasa: 8,
              modalidad: 'compuesto',
              amortizacion: 'saldo_insoluto',
              inicio: DateTime.utc(2025, 9, 16),
              diaPago: 15,
              cuota: 210000,
              limite: DateTime.utc(2027, 6, 23),
            ),
            const [],
            hoy: hoy,
          ),
        ];
        for (final e in EstrategiaPago.values) {
          final s = _simular(rs, hoy, e: e, extra: 0).paraLimites!;
          final con = _simular(
            rs,
            hoy,
            e: e,
            extra: s.extra,
            sugerencias: false,
          );
          expect(con.alcanza, isTrue);
          expect(con.tarde, isEmpty);
          expect(con.fechaLibre, s.fechaLibre);
          final menos = _simular(
            rs,
            hoy,
            e: e,
            extra: s.extra - 1000,
            sugerencias: false,
          );
          expect(menos.alcanza && menos.tarde.isEmpty, isFalse);
        }
      },
    );

    test('el extra sugerido siempre cumple y mil pesos menos no', () {
      final hoy = DateTime(2026, 11, 21);
      final rnd = math.Random(41);
      var revisados = 0;
      for (var c = 0; c < 400; c++) {
        final rs = _azar(rnd, hoy);
        for (final e in EstrategiaPago.values) {
          final base = _simular(rs, hoy, e: e, extra: 0);
          for (final s in [base.paraLimites, base.paraTerminar]) {
            if (s == null) continue;
            revisados++;
            bool cumple(PlanPago p) => identical(s, base.paraLimites)
                ? p.alcanza && p.tarde.isEmpty
                : p.alcanza;
            final con = _simular(
              rs,
              hoy,
              e: e,
              extra: s.extra,
              sugerencias: false,
            );
            expect(cumple(con), isTrue, reason: 'caso $c ${e.name}');
            expect(con.fechaLibre, s.fechaLibre, reason: 'caso $c');
            if (s.extra >= 1000) {
              final menos = _simular(
                rs,
                hoy,
                e: e,
                extra: s.extra - 1000,
                sugerencias: false,
              );
              expect(cumple(menos), isFalse, reason: 'caso $c ${e.name}');
            }
          }
        }
      }
      expect(revisados, greaterThan(100));
    });

    test('más extra no encarece sin cumplir más fechas', () {
      final hoy = DateTime(2026, 11, 21);
      final rnd = math.Random(47);
      for (var c = 0; c < 200; c++) {
        final rs = _azar(rnd, hoy);
        for (final e in EstrategiaPago.values) {
          PlanPago? antes;
          for (final x in [0, 50000, 100000, 200000, 400000, 800000]) {
            final p = _simular(rs, hoy, e: e, extra: x, sugerencias: false);
            final a = antes;
            if (a != null && a.alcanza) {
              expect(p.alcanza, isTrue, reason: 'caso $c $x');
              expect(_cumplidos(p), greaterThanOrEqualTo(_cumplidos(a)));
              if (_cumplidos(p) == _cumplidos(a) && !urgenteAntes(p, a)) {
                expect(
                  p.interesesTotales,
                  lessThanOrEqualTo(a.interesesTotales + 1),
                  reason: 'caso $c ${e.name} $x',
                );
              }
            }
            antes = p;
          }
        }
      }
    });
  });

  group('el último pago lleva el interés hasta el día de pago', () {
    for (final (nombre, d, abonos) in [
      (
        'sobre lo que falta',
        deudaPrueba(
          monto: 300000,
          tasa: 3,
          inicio: DateTime.utc(2026, 10, 19),
          diaPago: 19,
          cuota: 400000,
          amortizacion: 'saldo_insoluto',
        ),
        <AbonoInteres>[],
      ),
      (
        'sobre lo prestado, compuesto, día 31',
        deudaPrueba(
          monto: 3000000,
          tasa: 2.2,
          modalidad: 'compuesto',
          amortizacion: 'saldo_original',
          inicio: DateTime.utc(2026, 6, 30),
          diaPago: 31,
          cuota: 500000,
        ),
        [
          abonoPrueba(2026, 7, 31, 900000),
          abonoPrueba(2026, 8, 31, 900000),
          abonoPrueba(2026, 9, 30, 900000),
          abonoPrueba(2026, 10, 31, 500000),
        ],
      ),
    ]) {
      test(nombre, () {
        final hoy = DateTime(2026, 11, 1);
        final r = ResumenDeuda.calcular(d, abonos, hoy: hoy);
        final dia = math.min(d.diaPago!, 30);
        final enElDia = r.saldoAl(DateTime(2026, 11, dia));
        expect(enElDia, greaterThan(r.saldo));
        final plan = _simular([r], hoy);
        final paso = plan.orden.single;
        expect(paso.meses, 0);
        expect((paso.pagoEsteMes - enElDia).abs(), lessThanOrEqualTo(1));
        // Pagando eso en su día, queda en cero.
        final despues = ResumenDeuda.calcular(d, [
          ...abonos,
          abonoPrueba(2026, 11, dia, paso.pagoEsteMes),
        ], hoy: DateTime(2026, 11, dia));
        expect(despues.saldo, lessThanOrEqualTo(1));
        // La fecha estimada del detalle dice lo mismo.
        expect(r.liquidacionCon(d.cuotaMensual!, hoy).meses, 0);
      });
    }

    test('una cuota que no alcanza con el interés al día de pago no promete '
        'terminar este mes', () {
      final d = deudaPrueba(
        monto: 800000,
        tasa: 1,
        modalidad: 'compuesto',
        inicio: DateTime.utc(2026, 5, 27),
        diaPago: 24,
        cuota: 139000,
        amortizacion: 'saldo_insoluto',
      );
      final abonos = [
        abonoPrueba(2026, 6, 24, 139000),
        abonoPrueba(2026, 8, 24, 139000),
        abonoPrueba(2026, 9, 24, 139000),
        abonoPrueba(2026, 10, 24, 139000),
        abonoPrueba(2026, 11, 24, 139000),
      ];
      final hoy = DateTime(2026, 12, 1);
      final r = ResumenDeuda.calcular(d, abonos, hoy: hoy);
      expect(r.saldo, lessThan(139000));
      expect(r.saldoAl(DateTime(2026, 12, 24)), greaterThan(139000));
      expect(_simular([r], hoy).meses, 1);
    });

    test('cuenta el interés hasta el día de pago', () {
      final hoy = DateTime(2026, 11, 21);
      final r = ResumenDeuda.calcular(
        deudaPrueba(
          monto: 2000000,
          tasa: 1.5,
          amortizacion: 'saldo_insoluto',
          inicio: DateTime.utc(2026, 10, 21),
          diaPago: 30,
          cuota: 420000,
        ),
        const [],
        hoy: hoy,
      );
      expect(r.fraccionDelMes(1), closeTo(1 + 9 / 30, 1e-9));
      final p = PlanPago.simular(
        deudas: [r],
        estrategia: EstrategiaPago.avalancha,
        extraMensual: 0,
        hoy: hoy,
      );
      expect(p.meses, 5);
      expect(r.liquidacionCon(420000, hoy).meses, 5);
    });
  });

  group('sin día de pago, la fecha no depende del día en que se mira', () {
    test('del 24 de noviembre al 1 de diciembre sin pagar nada', () {
      final d = deudaPrueba(
        monto: 3000000,
        tasa: 4.5,
        amortizacion: 'saldo_original',
        inicio: DateTime.utc(2025, 10, 14),
        cuota: 170000,
      );
      final abonos = [
        for (final m in [11, 12]) abonoPrueba(2025, m, 10, 170000),
        for (final m in [2, 3, 4, 5, 6, 7, 8, 10, 11])
          abonoPrueba(2026, m, 10, 170000),
      ];
      DateTime? libre(DateTime hoy) => _simular([
        ResumenDeuda.calcular(d, abonos, hoy: hoy),
      ], hoy).fechaLibre;
      expect(libre(DateTime(2026, 11, 24)), libre(DateTime(2026, 12, 1)));
      expect(libre(DateTime(2026, 11, 24)), libre(DateTime(2026, 12, 13)));
    });
  });

  test('día 30 sobre lo prestado coincide con pagar de verdad', () {
    final hoy = DateTime(2026, 12, 1);
    final d = deudaPrueba(
      monto: 300000,
      tasa: 3,
      inicio: DateTime.utc(2026, 4, 30),
      diaPago: 30,
      cuota: 12000,
    );
    final r = ResumenDeuda.calcular(d, const [], hoy: hoy);
    final p = PlanPago.simular(
      deudas: [r],
      estrategia: EstrategiaPago.avalancha,
      extraMensual: 0,
      hoy: hoy,
    );
    // Lo real: pagar la cuota cada día 30 con el motor.
    final abonos = <AbonoInteres>[];
    var pagado = 0;
    int? real;
    for (var k = 0; k < 300; k++) {
      final ultimo = DateTime.utc(2026, 12 + k + 1, 0).day;
      final f = DateTime.utc(2026, 12 + k, math.min(30, ultimo));
      final s = ResumenDeuda.calcular(
        d,
        abonos,
        hoy: DateTime(f.year, f.month, f.day),
      ).saldo;
      final x = math.min(12000, s);
      abonos.add(AbonoInteres(fecha: f, monto: x));
      pagado += x;
      if (s - x <= 0) {
        real = k;
        break;
      }
    }
    expect(p.meses, real);
    expect(r.saldo + p.interesesTotales, closeTo(pagado, 1000));
  });
}
