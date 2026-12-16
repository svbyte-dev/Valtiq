import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/theme/theme.dart';
import 'package:valtiq/utils/fecha_civil.dart';
import 'package:valtiq/utils/form_widgets.dart';

/// Día 1 del mes de hace [meses] meses, como fecha civil.
DateTime mesesAtras(int meses) {
  final ahora = DateTime.now();
  return normalizarFechaCivil(DateTime(ahora.year, ahora.month - meses, 1));
}

/// Deja terminar las consultas a la base: corren fuera del reloj falso del
/// test, así que hay que darles tiempo real entre cuadros.
Future<void> asentar(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pumpAndSettle();
}

/// Monta [home] como la app real: en español de Colombia, tema oscuro, con
/// el tamaño de pantalla y la escala de texto dados.
Future<void> montarApp(
  WidgetTester t,
  Widget home, {
  Size size = const Size(1366, 900),
  double escala = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO')],
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(escala)),
        child: w!,
      ),
      home: home,
    ),
  );
  await asentar(t);
}

/// Desmonta la app y deja vencer los temporizadores pendientes (avisos que
/// se cierran solos y limpiezas de los streams de drift).
Future<void> desmontar(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 10));
}

/// El campo de texto del formulario que lleva la etiqueta [etiqueta].
Finder campo(String etiqueta) => find
    .descendant(
      of: find
          .ancestor(
            of: find.text(etiqueta),
            matching: find.byType(CampoEtiquetado),
          )
          .first,
      matching: find.byType(TextField),
    )
    .first;

Future<void> escribir(WidgetTester t, String etiqueta, String valor) async {
  await t.ensureVisible(campo(etiqueta));
  await t.pumpAndSettle();
  await t.enterText(campo(etiqueta), valor);
  await t.pump();
}

/// Lleva [f] a la vista y lo toca.
Future<void> tocar(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await asentar(t);
}

/// Quita el foco (cierra el teclado) y toca el botón de guardar [texto].
Future<void> guardar(WidgetTester t, String texto) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await tocar(t, find.text(texto));
}

/// Elige en el formulario de deuda el tipo con clave [clave] (banco,
/// tarjeta, persona...).
Future<void> elegirTipo(WidgetTester t, String clave) async {
  final selector = find.byType(DropdownButtonFormField<String>).first;
  await t.ensureVisible(selector);
  await t.pumpAndSettle();
  await t.tap(selector);
  await t.pumpAndSettle();
  await t.tap(
    find
        .descendant(
          of: find.byWidgetPredicate(
            (w) => w is DropdownMenuItem<String> && w.value == clave,
          ),
          matching: find.byType(Text),
        )
        .last,
  );
  await t.pumpAndSettle();
}

Future<void> irAlPlan(WidgetTester t) async {
  await t.tap(find.text('Plan de pago'));
  await asentar(t);
}

Future<int> insertarDeuda(
  AppDatabase db, {
  String nombre = 'D',
  int monto = 1000000,
  double tasa = 0,
  String tipoInteres = 'ninguno',
  String modalidad = 'simple',
  String amortizacion = 'saldo_original',
  String? tipo,
  DateTime? inicio,
  int? cuota,
  int? diaPago,
  DateTime? limite,
}) => db.deudasDao.insertDeuda(
  DeudasCompanion.insert(
    acreedorNombre: nombre,
    tipo: tipo == null ? const Value.absent() : Value(tipo),
    montoOriginal: monto,
    tasaInteres: Value(tasa),
    tipoInteres: Value(tipoInteres),
    modalidadCalculo: Value(modalidad),
    tipoAmortizacion: Value(amortizacion),
    fechaPrestamo: inicio ?? mesesAtras(3),
    cuotaMensual: Value(cuota),
    diaPago: Value(diaPago),
    fechaLimite: Value(limite),
  ),
);

Future<void> insertarPago(AppDatabase db, int deudaId, int monto, DateTime f) =>
    db.pagosDeudaDao.insertPago(
      PagosDeudaCompanion.insert(
        deudaId: deudaId,
        montoAbonado: monto,
        fechaPago: f,
      ),
    );
