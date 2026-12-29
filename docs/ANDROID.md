# Android — Guía de compilación e instalación

## Requisitos previos

- Flutter 3.50.4 o superior
- Android SDK (API 24+) instalado y configurado en `android/local.properties`:
  ```
  sdk.dir=/ruta/a/tu/android/sdk
  flutter.sdk=/opt/flutter
  ```
- JDK 17

## Build e instalación

```bash
# APK debug (para pruebas directas en dispositivo/emulador)
flutter build apk --debug

# APK release (requiere android/key.properties, ver abajo)
flutter build apk --release

# Instalar directamente en dispositivo conectado
flutter install

# Ejecutar en dispositivo/emulador conectado
flutter run
```

El APK de debug se genera en: `build/app/outputs/flutter-apk/app-debug.apk`

## Splash nativo

El proyecto usa `flutter_native_splash` (configurado en el bloque
`flutter_native_splash:` de `pubspec.yaml`) para el splash nativo de
Android, en vez del blanco por defecto de Flutter. Después de correr
`flutter pub get` — o cada vez que cambie la config de
`flutter_native_splash` en `pubspec.yaml` — hay que regenerar los
recursos nativos una vez:

```bash
dart run flutter_native_splash:create
```

Esto reescribe `android/app/src/main/res/drawable*/` y
`values*/styles.xml` con el color e imagen configurados. No es un paso
automático de `flutter pub get` ni de `flutter build`.

## Firma de release

`android/app/build.gradle.kts` define `signingConfigs.release` leyendo
credenciales desde `android/key.properties` (no versionado, no existe
en el repo):
```
storePassword=...
keyPassword=...
keyAlias=...
storeFile=/ruta/al/keystore.jks
```
Sin ese archivo, `flutter build apk --release` falla al resolver
`keystoreProperties["..."]`. El keystore y `key.properties` se
generan y guardan fuera del repo, solo en la máquina que compila el
release.

## Versiones SDK

| Parámetro | Valor |
|-----------|-------|
| `minSdkVersion` | 24 (Android 7.0 Nougat) |
| `compileSdk` | 36 |
| `targetSdk` | 36 (Android 16; Google Play lo exige desde agosto de 2026) |

Los tres son los de Flutter 3.50, sin forzar. Flutter dejó de admitir
Android 6 (API 23).

Herramientas: Gradle 9.5.0, AGP 9.3.3 y Kotlin 2.4.20. AGP 9.3.1, el de la
plantilla de Flutter 3.50.4, no sirve con JDK 17: su Lint se cae al compilar la
versión release. `gradle.properties` conserva `android.newDsl=false` y
`android.builtInKotlin=false` porque varios plugins aún usan la forma anterior.

`MainActivity.kt` es `FlutterFragmentActivity` (no `FlutterActivity`):
`local_auth` necesita una `FragmentActivity` para mostrar el
`BiometricPrompt` nativo del bloqueo con PIN/biometría.

### R8

La versión release pasa por R8 (`isMinifyEnabled` e `isShrinkResources`): quita
el código y los recursos sin uso y ofusca el resto. No hay reglas propias: las
de cada plugin bastan. El ícono de los avisos solo se nombra desde Dart, por
eso `res/raw/keep.xml` lo conserva.

R8 solo actúa en release: lo que use Kotlin o Java por su nombre hay que
probarlo con esa APK, no con la debug. `flutter build apk --release` va sin
`--no-pub`; con esa opción puede fallar por los plugins de desarrollo.

### Barras del sistema

Desde Android 15 la app se dibuja debajo de las barras de estado y navegación.
`AppTheme.barrasDelSistema` decide el color de sus íconos según el tema y
`main.dart` lo aplica a toda la app. En Android 14 o anterior, además, pinta la
barra de navegación con el fondo de la app.

## Permisos declarados

| Permiso | Motivo |
|---------|--------|
| `INTERNET` | Envío de correos SMTP |
| `POST_NOTIFICATIONS` | Notificaciones del SO (Android 13+) |
| `USE_BIOMETRIC` | Bloqueo de la app con huella/rostro (opcional, desactivado por defecto) |

En Android 13+ (API 33), el sistema muestra un diálogo pidiendo permiso de notificaciones la primera vez que se inicializa la app. Ese diálogo se pide DESPUÉS de que la app ya se muestra (`NotificationService.solicitarPermisoNotificaciones()`, llamado sin esperar tras `runApp()` en `main.dart`) — pedirlo antes bloqueaba el primer frame hasta que el usuario respondiera (corregido 2026-09-04).

## Diferencias de comportamiento vs Linux/Windows

| Característica | Linux/Windows | Android |
|----------------|---------------|---------|
| Notificaciones | dbus / Toast API | Notification channel `valtiq_recordatorios` |
| Icono de notificación | N/A | `@mipmap/ic_launcher` |
| Canal de notificación | N/A | Se crea automáticamente con la primera notificación |
| Tamaño mínimo de ventana | 800×600 (Win32) | N/A (el SO controla el layout) |
| Botón "atrás" | N/A | Funciona con `Navigator.pop` estándar de Flutter |
| Teclado | N/A | `adjustResize` configurado en AndroidManifest |

## Widgets de la pantalla de inicio

Tres widgets (mantener presionada la pantalla de inicio → Widgets → Valtiq):

| Widget | Qué hace |
|--------|----------|
| Anotar gasto | Abre `AnotarActivity` (Flutter con `anotarMain`, fondo oscurecido por Android, tarea aparte) para escribir "café 5000" y guardarlo. No pide PIN. |
| Deudas activas | Igual que la tarjeta de Inicio: lo que debes hoy. Al tocarlo abre Valtiq en Deudas. |
| Prestado activo | Igual que la tarjeta de Inicio: lo que te deben hoy. Al tocarlo abre Valtiq en Préstamos. |

Los de resumen traen calculados los totales de hoy y de los próximos 90
días (el interés cambia cada día) y muestran el del día; pasados esos días
sin abrir Valtiq piden abrirla. Solo usan vistas que acepta `RemoteViews`
(nada de `View` suelta). Código: `ResumenWidgets.kt`,
`AnotarActivity.kt`, `res/layout/widget_*.xml`, `res/xml/widget_*_info.xml`,
`lib/services/widgets_service.dart`, `lib/screens/anotar/anotar_rapido.dart`.
Paquete: `home_widget` (BSD-3, solo AndroidX: Glance, WorkManager).

## Limitaciones conocidas

- **Notificaciones programadas:** los recordatorios se programan en el sistema (`zonedSchedule`) y suenan con la app cerrada, también tras reiniciar. Límites: "Forzar detención" cancela los avisos hasta volver a abrir la app, y los correos solo se envían al abrirla. Ver `docs/background-notifications-android.md`.
- **SMTP en Android:** Funciona sobre red móvil y WiFi. En redes corporativas con firewall puede haber bloqueos de puertos SMTP (465, 587).
- **Fuentes:** Manrope y JetBrains Mono van incluidas en la app (`assets/fonts/`, licencia OFL). No se descarga nada de internet.

## Estructura de archivos Android relevantes

```
android/
  app/
    src/main/
      AndroidManifest.xml   # Permisos, intents y dataExtractionRules
      res/
        mipmap-*/           # Íconos de la app
        xml/
          data_extraction_rules.xml  # Excluye datos del respaldo en la nube y D2D
    build.gradle.kts        # Configuración de compilación
  build.gradle.kts          # Configuración raíz Gradle
  settings.gradle.kts       # Plugins Gradle
```
