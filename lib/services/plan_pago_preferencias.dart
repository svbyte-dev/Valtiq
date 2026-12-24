import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/database.dart';
import '../utils/fecha_civil.dart';
import 'deudas_calculos.dart';
import 'interes_calculator.dart';
import 'respaldo_automatico.dart';

/// La cuota de una deuda recién terminada, que el usuario puede decidir
/// seguir pagando a las demás (ver [PreferenciasPlan.cuotasLiberadas]).
class CuotaLiberada {
  const CuotaLiberada({
    required this.deuda,
    required this.monto,
    required this.desde,
  });

  final Deuda deuda;
  final int monto;

  /// Primer mes en que esa plata queda libre: el siguiente al último pago.
  final DateTime desde;

  /// Lo que de [monto] todavía no está libre en el mes de [hoy].
  int diferidoEn(DateTime hoy) =>
      _indiceMes(desde) > _indiceMes(hoy) ? monto : 0;
}

int _indiceMes(DateTime f) => f.year * 12 + f.month - 1;

/// Un aviso de cuota liberada ya atendido. Se identifica por la deuda (no
/// por la fecha de pago): volver a pagarla no lo repite. [monto] es lo que
/// se sumó al extra; 0 si el usuario lo descartó.
class LiberadaAtendida {
  const LiberadaAtendida({
    required this.deudaId,
    required this.monto,
    required this.desdeMes,
    this.ajustable = true,
  });

  final int deudaId;
  final int monto;

  /// Año × 12 + mes (desde 0) en que [monto] empieza a contar.
  final int desdeMes;

  /// El extra sigue siendo el que puso la app. Si el usuario escribió otro,
  /// ese es suyo y reabrir la deuda no lo toca.
  final bool ajustable;

  LiberadaAtendida sinAjuste() => LiberadaAtendida(
    deudaId: deudaId,
    monto: monto,
    desdeMes: desdeMes,
    ajustable: false,
  );

  /// Ya no suma nada al extra, pero el aviso sigue atendido.
  LiberadaAtendida sinMonto() => LiberadaAtendida(
    deudaId: deudaId,
    monto: 0,
    desdeMes: desdeMes,
    ajustable: false,
  );

  Map<String, dynamic> toJson() => {
    'deudaId': deudaId,
    'monto': monto,
    'desdeMes': desdeMes,
    'ajustable': ajustable,
  };

  static LiberadaAtendida? desdeJson(Object? json) {
    if (json is! Map) return null;
    final deudaId = json['deudaId'];
    final monto = json['monto'];
    final desdeMes = json['desdeMes'];
    if (deudaId is! int || monto is! int || monto < 0 || desdeMes is! int) {
      return null;
    }
    return LiberadaAtendida(
      deudaId: deudaId,
      monto: monto,
      desdeMes: desdeMes,
      ajustable: json['ajustable'] != false,
    );
  }
}

/// Lo que el usuario eligió en el Plan de pago: la estrategia (`null` =
/// "Automática", Valtiq usa la recomendada), el extra al mes y qué avisos
/// de cuota liberada ya atendió. Se guarda en las preferencias del
/// dispositivo y viaja en el respaldo.
class PreferenciasPlan {
  const PreferenciasPlan({
    required this.estrategia,
    required this.extra,
    this.liberadas = const [],
    this.excluidas = const {},
  });

  static const claveEstrategia = 'valtiq_plan_estrategia';
  static const claveExtra = 'valtiq_plan_extra';
  static const claveLiberadas = 'valtiq_plan_liberadas';
  static const claveExcluidas = 'valtiq_plan_excluidas';

  /// Cambia cada vez que se restaura un respaldo: el Plan de pago, si está
  /// abierto, vuelve a leer lo guardado.
  static final ValueNotifier<int> restauraciones = ValueNotifier(0);

  /// Cambia cada vez que una deuda sale del plan o vuelve: el Plan de pago y
  /// el detalle de la deuda, si están abiertos, se actualizan.
  static final ValueNotifier<int> cambiosFuera = ValueNotifier(0);

  /// Mayor que 0 mientras se importa un respaldo: los datos y las
  /// preferencias todavía no corresponden entre sí, así que no se ajusta
  /// nada.
  static int restaurando = 0;

  /// Valor guardado cuando el usuario deja que Valtiq elija.
  static const automatica = 'automatica';

  final EstrategiaPago? estrategia;
  final int extra;

  /// Avisos de cuota liberada ya atendidos (usados o descartados).
  final List<LiberadaAtendida> liberadas;

  /// Ids de las deudas que el usuario sacó del plan (una hipoteca a 20 años,
  /// por ejemplo). Siguen siendo deudas activas; el plan no las cuenta. Se
  /// guardan también las ya pagadas: si se reabren, siguen fuera.
  final Set<int> excluidas;

  bool estaFuera(Deuda d) => excluidas.contains(d.id);

  /// Parte del extra que recién empieza después del mes de [hoy]: la cuota
  /// de una deuda terminada este mes ya se usó este mes, no se cuenta dos
  /// veces.
  int extraDiferido(DateTime hoy) => liberadas.fold(
    0,
    (s, l) => l.desdeMes > _indiceMes(hoy) ? s + l.monto : s,
  );

  /// Cuotas de deudas terminadas este mes o el anterior cuyo aviso sigue
  /// sin atender, de la más reciente a la más antigua. Las más viejas no se
  /// ofrecen: esa plata seguramente ya tiene otro destino.
  List<CuotaLiberada> cuotasLiberadas(
    List<ResumenDeuda> terminadas,
    DateTime hoy,
  ) {
    final atendidas = {for (final l in liberadas) l.deudaId};
    final mesActual = _indiceMes(hoy);
    final salida = <CuotaLiberada>[];
    for (final r in terminadas) {
      final real = r.deuda.fechaPagoReal;
      final cuota = r.deuda.cuotaMensual;
      if (real == null || cuota == null || cuota <= 0) continue;
      final f = fechaCivilGuardada(real);
      final mes = _indiceMes(f);
      if (mes > mesActual || mes < mesActual - 1) continue;
      if (atendidas.contains(r.deuda.id)) continue;
      salida.add(
        CuotaLiberada(
          deuda: r.deuda,
          monto: cuota,
          desde: DateTime(f.year, f.month + 1),
        ),
      );
    }
    salida.sort((a, b) {
      final porMes = b.desde.compareTo(a.desde);
      return porMes != 0 ? porMes : a.deuda.id.compareTo(b.deuda.id);
    });
    return salida;
  }

  /// Sin nada guardado (o con un valor desconocido) es "Automática".
  static EstrategiaPago? estrategiaDesdeClave(String? clave) {
    for (final e in EstrategiaPago.values) {
      if (e.clave == clave) return e;
    }
    return null;
  }

  static Future<PreferenciasPlan> leer() async {
    final prefs = await SharedPreferences.getInstance();
    return PreferenciasPlan(
      estrategia: estrategiaDesdeClave(prefs.getString(claveEstrategia)),
      extra: prefs.getInt(claveExtra) ?? 0,
      liberadas: _leerLiberadas(prefs.getString(claveLiberadas)),
      excluidas: _leerExcluidas(prefs.getStringList(claveExcluidas)),
    );
  }

  static Set<int> _leerExcluidas(List<String>? lista) => {
    for (final t in lista ?? const <String>[]) ?int.tryParse(t),
  };

  static Future<void> _guardarExcluidas(
    SharedPreferences prefs,
    Set<int> ids,
  ) => ids.isEmpty
      ? prefs.remove(claveExcluidas)
      : prefs.setStringList(claveExcluidas, [
          for (final id in ids.toList()..sort()) '$id',
        ]);

  /// Saca la deuda [deudaId] del plan, o la devuelve si [fuera] es falso.
  static Future<PreferenciasPlan> ponerFuera(
    int deudaId, {
    required bool fuera,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = _leerExcluidas(prefs.getStringList(claveExcluidas));
    if (fuera ? ids.add(deudaId) : ids.remove(deudaId)) {
      await _guardarExcluidas(prefs, ids);
      RespaldoAutomatico.programar();
      cambiosFuera.value++;
    }
    return leer();
  }

  /// Tras borrar deudas: olvida las que ya no existen.
  static Future<void> olvidarBorradas(AppDatabase db) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = _leerExcluidas(prefs.getStringList(claveExcluidas));
    if (ids.isEmpty) return;
    final existen = {for (final d in await db.deudasDao.getAllDeudas()) d.id};
    if (ids.every(existen.contains)) return;
    await _guardarExcluidas(prefs, ids.intersection(existen));
  }

  static List<LiberadaAtendida> _leerLiberadas(String? texto) {
    if (texto == null) return const [];
    try {
      final lista = jsonDecode(texto);
      if (lista is! List) return const [];
      return lista
          .map(LiberadaAtendida.desdeJson)
          .whereType<LiberadaAtendida>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _guardarLiberadas(
    SharedPreferences prefs,
    List<LiberadaAtendida> lista,
  ) => prefs.setString(
    claveLiberadas,
    jsonEncode([for (final l in lista) l.toJson()]),
  );

  /// "Seguir pagándolos": suma la cuota al extra y deja el aviso atendido,
  /// las dos cosas juntas. Tocarlo dos veces no suma dos veces.
  static Future<PreferenciasPlan> usarLiberada(CuotaLiberada c) =>
      _atender(c, usar: true);

  /// "Ahora no": el aviso no vuelve a salir y el extra no cambia.
  static Future<PreferenciasPlan> descartarLiberada(CuotaLiberada c) =>
      _atender(c, usar: false);

  static Future<PreferenciasPlan> _atender(
    CuotaLiberada c, {
    required bool usar,
  }) async {
    final actual = await leer();
    if (actual.liberadas.any((l) => l.deudaId == c.deuda.id)) return actual;
    final prefs = await SharedPreferences.getInstance();
    await _guardarLiberadas(prefs, [
      ...actual.liberadas,
      LiberadaAtendida(
        deudaId: c.deuda.id,
        monto: usar ? c.monto : 0,
        desdeMes: _indiceMes(c.desde),
      ),
    ]);
    if (usar) await prefs.setInt(claveExtra, actual.extra + c.monto);
    return leer();
  }

  /// Si una deuda cuya cuota se sumó al extra volvió a estar activa, esa
  /// cuota ya se cobra otra vez por su lado: se le quita al extra para no
  /// contarla dos veces, salvo que el usuario haya escrito otro extra. El
  /// aviso queda atendido: sale una sola vez por deuda.
  static Future<PreferenciasPlan> reconciliar(Set<int> idsActivas) async {
    final actual = await leer();
    if (restaurando > 0) return actual;
    final reabiertas = [
      for (final l in actual.liberadas)
        if (idsActivas.contains(l.deudaId) && l.monto > 0) l,
    ];
    if (reabiertas.isEmpty) return actual;
    final prefs = await SharedPreferences.getInstance();
    final quitar = reabiertas.fold<int>(
      0,
      (s, l) => l.ajustable ? s + l.monto : s,
    );
    await _guardarLiberadas(prefs, [
      for (final l in actual.liberadas)
        idsActivas.contains(l.deudaId) ? l.sinMonto() : l,
    ]);
    if (quitar > 0) {
      final extra = actual.extra - quitar;
      await prefs.setInt(claveExtra, extra < 0 ? 0 : extra);
    }
    return leer();
  }

  static Future<void> guardarEstrategia(EstrategiaPago? e) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(claveEstrategia, e?.clave ?? automatica);
    RespaldoAutomatico.programar();
  }

  /// Guarda el extra al mes. Lo que escribe el usuario manda: reabrir una
  /// deuda ya no se lo baja. Los botones de la app ("+$X", "Usar este
  /// extra") pasan [escritoPorUsuario] en `false`: solo suman sobre el extra
  /// que ya incluye las cuotas liberadas, así que esas cuotas siguen
  /// saliendo del extra si su deuda se reabre.
  static Future<void> guardarExtra(
    int extra, {
    bool escritoPorUsuario = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final valor = extra < 0 ? 0 : extra;
    if (escritoPorUsuario && prefs.getInt(claveExtra) != valor) {
      final atendidas = _leerLiberadas(prefs.getString(claveLiberadas));
      if (atendidas.any((l) => l.ajustable)) {
        await _guardarLiberadas(prefs, [
          for (final l in atendidas) l.sinAjuste(),
        ]);
      }
    }
    await prefs.setInt(claveExtra, valor);
    RespaldoAutomatico.programar();
  }

  /// Para el respaldo.
  Map<String, dynamic> toJson() => {
    'estrategia': estrategia?.clave ?? automatica,
    'extra': extra,
    if (liberadas.isNotEmpty)
      'liberadas': [for (final l in liberadas) l.toJson()],
    if (excluidas.isNotEmpty)
      'excluidas': [for (final id in excluidas.toList()..sort()) id],
  };

  /// Restaura lo que traiga un respaldo; lo que falte o no sea válido se
  /// deja como está. Un respaldo sin plan de pago conserva la estrategia y
  /// el extra de este dispositivo, pero sus avisos atendidos ya no se
  /// ajustan: apuntan a deudas por su id, y el respaldo trae sus propias
  /// deudas con ids que pueden ser de otras. Reabrir una de ellas no le
  /// quita nada al extra. Uno con plan pero sin avisos, sí los limpia: su
  /// extra no las incluye. Las deudas fuera del plan se toman del respaldo;
  /// sin plan, o sin esa lista (respaldos de antes), todas vuelven al plan.
  static Future<void> restaurar(Object? json) async {
    final prefs = await SharedPreferences.getInstance();
    if (json is! Map) {
      final atendidas = _leerLiberadas(prefs.getString(claveLiberadas));
      if (atendidas.any((l) => l.monto > 0)) {
        await _guardarLiberadas(prefs, [
          for (final l in atendidas) l.sinMonto(),
        ]);
      }
      await prefs.remove(claveExcluidas);
      restauraciones.value++;
      return;
    }
    final excluidas = json['excluidas'];
    await _guardarExcluidas(prefs, {
      if (excluidas is List)
        for (final id in excluidas)
          if (id is num) id.toInt(),
    });
    final liberadas = json['liberadas'];
    if (liberadas is List) {
      await _guardarLiberadas(
        prefs,
        liberadas
            .map(LiberadaAtendida.desdeJson)
            .whereType<LiberadaAtendida>()
            .toList(),
      );
    } else {
      await prefs.remove(claveLiberadas);
    }
    final estrategia = json['estrategia'];
    if (estrategia is String) {
      await prefs.setString(
        claveEstrategia,
        estrategiaDesdeClave(estrategia)?.clave ?? automatica,
      );
    }
    final extra = json['extra'];
    if (extra is num && extra >= 0) {
      await prefs.setInt(claveExtra, extra.round());
    }
    restauraciones.value++;
  }

  /// Lo que el plan dice pagarle a la deuda [deudaId] este mes (mínimo +
  /// extra, descontando lo ya pagado este mes), con lo que el usuario
  /// eligió en el Plan de pago. `null` si no es una deuda activa o si este
  /// mes ya no le toca nada.
  ///
  /// Nunca falla: si algo sale mal devuelve `null` (es una ayuda; no debe
  /// impedir registrar un pago).
  static Future<int?> pagoDelPlan(AppDatabase db, int deudaId) async {
    try {
      return await _pagoDelPlan(db, deudaId);
    } catch (_) {
      return null;
    }
  }

  static Future<int?> _pagoDelPlan(AppDatabase db, int deudaId) async {
    final hoy = DateTime.now();
    final guardadas = await leer();
    if (guardadas.excluidas.contains(deudaId)) return null;
    final deudas = [
      for (final d in await db.deudasDao.getDeudasActivas())
        if (!guardadas.estaFuera(d)) d,
    ];
    if (!deudas.any((d) => d.id == deudaId)) return null;
    final resumenes = [
      for (final d in deudas)
        ResumenDeuda.calcular(d, [
          for (final p in await db.pagosDeudaDao.getPagosDeDeuda(d.id))
            AbonoInteres(fecha: p.fechaPago, monto: p.montoAbonado),
        ], hoy: hoy),
    ];
    final prefs = await reconciliar({for (final d in deudas) d.id});
    // Lo pagado de más este mes a una deuda ya terminada cuenta como extra.
    final terminadas = <ResumenDeuda>[
      for (final d in await db.deudasDao.getDeudasPagadas())
        if (!prefs.estaFuera(d) &&
            d.fechaPagoReal != null &&
            _indiceMes(fechaCivilGuardada(d.fechaPagoReal!)) == _indiceMes(hoy))
          ResumenDeuda.calcular(d, [
            for (final p in await db.pagosDeudaDao.getPagosDeDeuda(d.id))
              AbonoInteres(fecha: p.fechaPago, monto: p.montoAbonado),
          ], hoy: hoy),
    ];
    final plan = PlanPago.elegir(
      deudas: resumenes,
      elegida: prefs.estrategia,
      extraMensual: prefs.extra,
      extraDiferido: prefs.extraDiferido(hoy),
      terminadas: terminadas,
      hoy: hoy,
      conSugerencias: false,
    ).plan;
    for (final p in plan.orden) {
      if (p.resumen.deuda.id == deudaId) {
        return p.pagoEsteMes > 0 ? p.pagoEsteMes : null;
      }
    }
    return null;
  }
}
