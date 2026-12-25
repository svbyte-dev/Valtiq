import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'db/database.dart';
import 'screens/lock/app_lock_overlay.dart';
import 'screens/splash_screen.dart';
import 'services/app_lock_service.dart';
import 'screens/anotar/anotar_rapido.dart';
import 'services/categorias_service.dart';
import 'services/crypto_service.dart';
import 'services/widgets_service.dart';
import 'services/notification_service.dart';
import 'services/perfil_service.dart';
import 'services/respaldo_automatico.dart';
import 'theme/theme.dart';
import 'utils/format.dart';
import 'utils/preferencia_menu.dart';

final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier(
  ThemeMode.system,
);

/// Falso mientras la app está bloqueada esperando PIN/biometría. `main()`
/// lo pone en `false` antes de `runApp` si arranca bloqueada;
/// `AppLockOverlay` lo pone en `true` al desbloquear. `ShellScreen` lo usa
/// para no mostrar avisos (diálogos/SnackBars con info real, ej. "se perdió
/// la config SMTP" o "se desactivaron N ingresos") hasta que la app esté
/// realmente desbloqueada — `ShellScreen` monta igual aunque el bloqueo
/// esté activo (el bloqueo es solo un overlay visual encima, no pausa la
/// navegación de `SplashScreen`), así que sin este chequeo esos avisos se
/// dispararían mientras la pantalla de bloqueo todavía está tapando todo:
/// un hueco de seguridad real, no solo cosmético — información real
/// quedaría lista/mostrándose antes de que alguien probara el PIN.
final ValueNotifier<bool> appDesbloqueadaNotifier = ValueNotifier(true);

/// Verdadero cuando se puede actuar sobre los datos: la app está visible y,
/// si hay bloqueo, ya se pasó. Se diferencia de [appDesbloqueadaNotifier] en
/// que vuelve a falso cada vez que la app sale de la vista, hasta que
/// `AppLockOverlay` confirma si toca pedir el PIN de nuevo.
final ValueNotifier<bool> sesionAbiertaNotifier = ValueNotifier(true);

final _navegador = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized().addObserver(
    AtrasConBloqueo(_navegador),
  );
  final db = AppDatabase(AppDatabase.openConnection());

  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('valtiq_theme');
  if (saved == 'light') {
    themeModeNotifier.value = ThemeMode.light;
  } else if (saved == 'dark') {
    themeModeNotifier.value = ThemeMode.dark;
  }

  // El color de acento ya no es personalizable (identidad visual fija).
  // Se borra la preferencia vieja para no dejar basura en instalaciones
  // que la tenían guardada.
  await prefs.remove('valtiq_acento');

  await PerfilService.cargar();
  await CategoriasService.iniciar(db);
  await cargarMontosOcultos();
  await cargarMenuSuperior();

  await CryptoService.init();
  await NotificationService.init();
  unawaited(NotificationService.sincronizar(db));
  NotificationService.observarCambios(db);
  unawaited(NotificationService.revisarIngresosUnicosVencidos(db));

  // Cargado ANTES de runApp (misma convención que el tema arriba) para
  // que el primer frame ya sepa si debe arrancar bloqueada — evita mostrar
  // contenido real sin proteger mientras se resuelve un Future async. Barato
  // acá: SharedPreferences.getInstance() ya está en caché por el `prefs` de
  // arriba, así que este await no agrega I/O real.
  final bloqueoInicial = await AppLockService.bloqueoActivo();
  if (bloqueoInicial) {
    appDesbloqueadaNotifier.value = false;
    sesionAbiertaNotifier.value = false;
  }

  runApp(ValtiqApp(db: db, bloqueoInicial: bloqueoInicial));

  unawaited(AppLockService.protegerHash());

  // Widgets de Android: los de deudas y préstamos se mantienen al día
  // mientras la app está abierta.
  WidgetsService.iniciar(db);

  // Copia automática en la carpeta de documentos: sobrevive a "Borrar
  // datos" y a desinstalar.
  unawaited(RespaldoAutomatico.iniciar(db));

  // Después de runApp: en Android 13+ esto espera la respuesta real del
  // diálogo nativo de permisos. Si corriera antes de runApp (como hacía
  // NotificationService.init() antes), el primer frame de la app quedaría
  // bloqueado hasta que el usuario decida — así la app ya se ve mientras
  // el diálogo aparece encima.
  unawaited(NotificationService.solicitarPermisoNotificaciones());
}

/// Arranque de la ventana "Anotar gasto" que abre el widget de Android
/// (`AnotarActivity` en Kotlin). Corre aparte de la app principal: su propia
/// conexión a la base, sin splash ni bloqueo con PIN: solo agrega un gasto y
/// no muestra nada de lo guardado.
@pragma('vm:entry-point')
Future<void> anotarMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(AppDatabase.openConnection());
  final prefs = await SharedPreferences.getInstance();
  final tema = switch (prefs.getString('valtiq_theme')) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  // Primero se dibuja la ventana y después se cargan las categorías: así
  // aparece apenas se toca el widget (la pantalla se actualiza cuando
  // llegan).
  unawaited(CategoriasService.iniciar(db));
  unawaited(RespaldoAutomatico.iniciar(db, alAbrir: false));
  runApp(
    MaterialApp(
      title: 'Anotar gasto',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: tema,
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AnotarRapidoScreen(
        db: db,
        // El fondo oscuro lo pone la ventana de Android desde el primer
        // instante (styles.xml), antes de que arranque Flutter.
        oscurecerFondo: false,
        alCerrar: () async {
          // Lo anotado queda en la copia automática antes de cerrar.
          await RespaldoAutomatico.ahora();
          await db.close();
          await SystemNavigator.pop();
        },
      ),
    ),
  );
}

class ValtiqApp extends StatelessWidget {
  const ValtiqApp({super.key, required this.db, required this.bloqueoInicial});

  final AppDatabase db;
  final bool bloqueoInicial;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Valtiq',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          // Cambio de tema: fundido un poco más largo y con arranque y
          // frenado suaves. El valor por defecto (200 ms, lineal) se sentía
          // como un parpadeo brusco entre negro y beige.
          themeAnimationDuration: const Duration(milliseconds: 450),
          themeAnimationCurve: Curves.easeInOutCubic,
          navigatorKey: _navegador,
          locale: const Locale('es', 'CO'),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('es', 'CO')],
          home: SplashScreen(db: db),
          builder: (context, child) => AppLockOverlay(
            initiallyLocked: bloqueoInicial,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}
