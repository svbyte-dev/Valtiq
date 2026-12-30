# Changelog

## Sin publicar

- **Tarjetas de Inicio que se tocan:** cada total abre su lista. "Deudas
  activas" va a Deudas, "Prestado activo" a Préstamos, y los ingresos, los
  gastos fijos y los del día a día a su pestaña de Finanzas. Igual en celular
  y en PC.
- **Flutter 3.50.4** (antes 3.32.1), con Gradle, AGP y Kotlin al día. Valtiq
  pide ahora Android 7.0 o superior; Android 6 deja de estar soportado.
- **Barras del teléfono:** la hora, la batería y los botones de navegación se
  leen siempre. En tema claro salían blancos sobre crema en Ajustes, los
  formularios y los detalles.
- **App de Android reducida con R8:** sin el código que no se usa.
- **Importar datos en Android:** ya no daña las tildes ("Tecnología" quedaba
  "TecnologÃ­a"). El archivo exportado siempre estuvo bien: volver a importarlo
  corrige los nombres.
- **Letra grande y pantallas angostas:** los nombres, montos y botones ya no se
  cortan ni desaparecen. En Préstamos, la fecha de vencimiento podía tapar el
  nombre de la persona. Los títulos de Inicio se leen completos. En las
  ventanas de confirmar siempre se llega a los botones.
- **Nombres que empiezan con emoji:** el círculo de iniciales ya no muestra un
  símbolo dañado.
- **Anotar gasto en horizontal:** la ventana del widget no cabía; ahora se
  desliza.

## 1.9.2 (2026-12-24)

- **Copia automática:** Valtiq guarda sola una copia de tus datos en
  Documents/Valtiq después de cada cambio (un archivo por día, se conservan
  los últimos 10). Sigue ahí aunque borres los datos de la app o la
  desinstales; al abrirla vacía, ofrece traer tus datos de vuelta, y lo
  vuelve a preguntar si la cierras sin responder.
  "Abrir una copia" vuelve al día que elijas y "Borrar todo" también borra
  las copias.
  Si borras una copia o la carpeta con un gestor de archivos, la siguiente se
  vuelve a guardar sin problema. Si una copia no se puede guardar (por
  ejemplo, sin espacio), Valtiq avisa y la anterior queda intacta.
- **Exportar datos en Android:** antes fallaba siempre con "No se pudo
  exportar los datos."; ahora abre la pantalla "Guardar en" del sistema, y
  termina aunque Android cierre la app mientras eliges el lugar.
- **Política de privacidad:** enlace en Acerca de. Ahora aclara que un
  servicio como OneDrive puede subir tus copias, y la pantalla Copia de
  seguridad, que no están cifradas.
- **Sacar una deuda del Plan de pago:** el menú de cada deuda en "Orden de
  pago" la deja fuera del plan (por ejemplo, una hipoteca a 20 años). Deja de
  contar en la fecha de libre de deudas y no recibe extra; sigue en Activas y
  en los recordatorios. Se devuelve con "Volver al plan" desde el plan o desde
  el detalle de la deuda, y viaja en las copias.
- **"Ya pagué" en los recordatorios:** un botón en la tarjeta y en la
  notificación (Android y Linux) que calla el aviso hasta el próximo mes; si
  no se repite, pasa a Inactivos. Se puede deshacer. En préstamos dice "Ya me
  pagaron". Solo calla el aviso: el pago de una deuda se registra en Deudas.
- **Texto de "Cada día":** decía que avisaba "hasta la fecha"; en realidad
  sigue hasta 7 días después, o hasta que toques "Ya pagué".
- **Avisos que se perdían en Android:** si abrías Valtiq entre la hora de un
  recordatorio y el momento en que Android lo entrega (puede tardar varios
  minutos), ese aviso no sonaba. Lo mismo pasaba al crear o editar otro
  recordatorio en ese rato. Ahora aparece en ese momento.
- **Mensuales con un solo aviso:** con muchos días de anticipación podían
  avisar dos veces de la misma fecha.
- **PIN más seguro:** después de 5 intentos fallidos hay que esperar (de 30
  segundos a 15 minutos). En Android, el hash del PIN pasa al almacén seguro
  del sistema; el PIN de siempre sigue sirviendo. Con la app bloqueada, ni un
  lector de pantalla ni un teclado físico llegan a lo que hay detrás, y el
  botón Atrás no cierra un formulario a medio llenar. Cambiar la hora del
  dispositivo ya no evita que pida el PIN.
- **Abre aunque falle el almacén seguro de Android:** antes se quedaba en el
  logo.
- **Recordatorios del día 29, 30 o 31:** después de un mes corto, los avisos
  programados en Android ya usan el día elegido y no el del mes corto.

## 1.9.1 (2026-11-24)

- **Android 16:** la app apunta a Android 16 (API 36), como pide Google Play.
- **Pago mínimo de $0:** se guarda como "sin pago mínimo" en vez de un 0.
- **Windows:** GitHub compila un instalador (menú Inicio, acceso directo
  en el escritorio, desinstalar desde Configuración) y un zip portátil, y
  los adjunta a cada versión. Probada en Windows: deja de ser experimental.
- **Google Play:** gráfico destacado y capturas 9:16 con datos inventados.

## GitHub listo para abrirse (2026-11-24)

- **README nuevo:** capturas con datos inventados (`docs/capturas/`), qué
  hace hoy el Plan de pago y Windows marcado como experimental.
- **Reportes:** plantillas en español para errores e ideas, y `SECURITY.md`
  para avisar problemas de seguridad en privado.
- **Textos de tienda:** el Plan de pago descrito como funciona hoy.
- **Finanzas:** un ingreso único ahora dice "Único" (antes "Unico").

## Revisión del Plan de pago (2026-11-24)

- **Respaldo más seguro:** la foto de un respaldo solo se guarda con una
  extensión de imagen conocida y con tamaño máximo; un archivo manipulado
  ya no puede escribir fuera de la carpeta de Valtiq.
- **Respaldos viejos:** los de antes de septiembre de 2026 pasan sus fechas a
  día civil al importarlos; un pago hecho el día en que se marcó pagada
  vuelve a contar.
- **Extra sugerido:** ya no dice que ningún extra alcanza tras "Seguir
  pagándolos" con una fecha límite este mes.
- **Cuotas liberadas:** los botones "+$X" y "Usar este extra" no impiden
  sacar la cuota del extra si la deuda se reabre. Un respaldo sin plan ya no
  resta cuotas de otras deudas.
- **Pasar a pagadas al editar:** usa la fecha del último pago, no hoy.
- **Hora del recordatorio:** solo viaja si la elegiste.
- **Importar:** si fallan las preferencias del plan, la importación no se ve
  como fallida.
- **Velocidad:** "Liquidar" y el aviso de cuota liberada no se recalculan en
  cada tecla o redibujo.

## Plan de pago exacto y respaldo con perfil (2026-11-24)

- **Último pago:** "Este mes paga" y "Lo del plan" incluyen el interés hasta
  el día de pago; antes el último pago quedaba corto y la deuda no se
  cerraba.
- **Fechas límite:** lo que sobra va de verdad primero a la vencida y a las
  fechas cercanas cuando el interés queda casi igual; una urgente que igual
  llega tarde no encarece mucho el plan.
- **Sin día de pago:** se proyecta con el día en que empezó la deuda; la
  fecha ya no cambia según el día en que abres la app.
- **Cálculo fino:** el plan mide el interés como el calculador de la app (un
  saldo de $1 ya no suma un mes de interés).
- **Automática:** los botones "+$X" y el extra sugerido prevén el cambio de
  estrategia.
- **Respaldo:** lleva nombre, apellido, foto y la hora del recordatorio
  diario.

## Campo de monto nuevo y plan más rápido (2026-11-22)

- **Campos de monto:** se reescribieron. Una sola regla lee el valor al pegar
  y guardar. Los centavos se ignoran sin redondear y lo que no se pueda leer
  con certeza se rechaza. Borrar un dígito ya no daña el resto del número.
- **Plan de pago:** recalcula mucho más rápido, también con avisos de cuota
  liberada. Ya no dice "no terminas" en casos donde otro orden sí termina.
- **Calculadora de cuota:** su resultado desaparece si cambias un dato.
- **Extra sugerido:** el aviso dice cuándo solo alcanza si empiezas este mes.
- **Presupuestos:** un monto ilegible ya no borra el presupuesto.
- **Orden de pago:** tocar una deuda abre su detalle.
- **Montos:** se escriben solo con números; coma y punto no hacen nada.
- **Prioridad:** lo que sobra va primero a deudas vencidas y a fechas límite
  a 3 meses o menos, sin cambiar cuotas. Automática prefiere cumplir fechas.
- **Aviso "Terminaste":** sale una sola vez por deuda.
- **Textos del Plan:** si este mes pagas distinto del total mensual, la
  tarjeta "Libre de deudas en" lo dice. "Extra al mes" explica qué es el
  extra, y "Orden de pago" aclara que el número dice a cuál va primero el
  extra, no cuál terminas antes.
- **Gráfica "Cuánto debes mes a mes":** lo que debes hoy al inicio, "$0" y el
  mes al final, y el nombre de cada deuda en el punto donde la terminas (antes,
  un número).
- **Fechas límite:** con 5 o más deudas, Avalancha vuelve a comparar todos los
  órdenes que protegen esas fechas.

## Plan con muchas deudas y campos de monto (2026-11-22)

- **Plan con 5 o más deudas:** Avalancha busca mejores órdenes con un límite
  fijo de cálculos. Ya no dice "no terminas" cuando otro orden sí termina, y
  paga menos intereses.
- **Cuota sugerida:** si ya abonaste este mes, llega a tiempo a la fecha
  límite.
- **Campos de monto:** `1,500,000` ahora es 1.500.000 (antes guardaba $1).
  Más de 12 dígitos o un pegado ambiguo se rechazan sin cambiar el valor.
  Supr junto a un punto, reemplazar una selección y los ceros a la izquierda
  funcionan bien.
- **Calculadora de cuota:** el resultado sale debajo del campo y ya no tapa
  "Guardar deuda".
- **Extra sugerido:** si solo alcanza empezando este mes, el aviso lo dice.

## Plan de pago más simple y rápido; datos y formularios (2026-11-21)

- **Plan:** se simplificó el reparto. Compara unos pocos órdenes de pago y
  usa el que termina, cumple más fechas límite y cobra menos. El extra
  sugerido siempre cumple al aplicarlo, más extra nunca empeora el plan y el
  cálculo con 12 deudas pasó de segundos a milisegundos.
- **Liquidar con fecha pasada** deja la deuda exactamente en $0 aunque haya
  pagos posteriores, también en Préstamos.
- **"N meses"** son exactamente N pagos aunque ya hayas abonado este mes.
- **Cuota liberada:** no se cuenta dos veces y nunca pisa el extra que
  escribiste. Restaurar un respaldo con el Plan abierto conserva lo elegido.
- **Campos de monto:** la coma ya no multiplica; lo que no es un monto se
  rechaza y el cursor se queda donde estaba.
- **Formularios:** la cuota que propone la app siempre se puede guardar;
  subir el monto de una deuda pagada la reabre; banco y tarjeta avisan cómo
  se calcula el interés; fechas anteriores a 2000 ya no rompen el selector.

## Motor de intereses y pantallas de deudas: segunda tanda (2026-11-21)

- **Intereses:** un pago con fecha anterior al inicio ya no suma interés de
  más. En compuesto sobre lo que falta, el interés que un abono no cubre
  sigue capitalizando (**cambia el saldo de las deudas compuesto + "lo que
  falta" con abonos parciales**). Los días ya no dependen del cambio de
  hora. Un pago con fecha futura no cuenta en ningún modo hasta su fecha.
- **Proyecciones:** el interés atrasado ya no se trata como capital, y se
  cuenta el interés hasta tu día de pago real.
- **Avalancha** busca el orden que menos intereses cobra, también con
  interés sobre lo prestado.
- **Tasas** con todos sus decimales; no se aceptan formatos como `1e2`.
  **Montos pegados** con centavos ya no se multiplican.
- **Deudas:** una activa en $0 ya no rompe el plan; quitar un pago reabre la
  deuda; liquidar con fecha pasada usa el saldo de ese día; el próximo pago
  avanza tras pagar el mes; "Venció" cuando el límite pasó; textos más
  claros y sin desbordes en pantallas pequeñas.
- **Formularios:** borrar la tasa no pierde lo elegido, banco y tarjeta
  proponen "lo que falta por pagar", y la fecha límite no puede ser anterior
  al inicio.

## Plan de pago: fechas, límites y cuotas corregidos (2026-11-21)

- **Al terminar una deuda** el plan ya no promete una fecha que no vas a
  cumplir ni sube tu extra solo. Te avisa "Terminaste A: te quedan $X libres
  al mes" y con un toque sigues pagándolos a las demás. El aviso sale una
  vez, no cuenta dos veces la plata de este mes y, si reabres la deuda, su
  cuota sale del extra.
- **Fechas límite:** lo justo para cumplirlas va primero y el resto sigue
  avalancha o bola de nieve; el extra sugerido es el mínimo real (en el caso
  de prueba bajó de $1.558.000 a $126.000).
- **"N meses" son N pagos** en la calculadora de Deudas y Préstamos y en las
  cuotas sugeridas. Con fecha límite (o fecha pactada) manda esa fecha.
- **Último pago:** si abonaste parte de la última cuota, el plan dice lo que
  falta; con una cuota mayor que el saldo, plan y tarjeta dan la misma fecha.
- **Límite antes del día de pago:** sigue a tiempo, pero la app avisa que
  hay que pagar antes de esa fecha y la tarjeta muestra el límite.
- **Límite este mes en una deuda nueva:** ya se puede pagar este mes.
- **Deudas que empiezan en el futuro** no cobran cuota ni interés antes de
  empezar.

## Fecha límite vencida dentro del mismo mes (2026-11-19)

- Una fecha límite que ya pasó pero es de este mismo mes (límite el 10, hoy
  19) ahora sale como "ya pasó" en el plan de pago, en vez de "termina
  después de su fecha límite" con un extra que no podía cumplirse.

## Pago mínimo sugerido: plazos realistas y día de pago (2026-11-19)

- **Sugerencias según lo que debes:** el plazo ya no es siempre 3 años
  (100.000 salía en cuotas de $3.000 hasta 2029). Hasta 500.000: 6 meses
  (rápido 3); hasta 2 millones: 12 (6); hasta 10 millones: 24 (12); más:
  36 (12).
- **El día de pago cuenta:** una deuda que empezó este mes antes de su día
  de pago ya tiene pago este mes, y si el día de pago cae después del día
  de la fecha límite, ese último mes no cuenta (sugerencias, avisos del
  formulario y del plan de pago).
- **Aviso corregido sin interés:** un pago diminuto en una deuda sin interés
  ya no dice que "el interés se come el pago"; dice que tardarías más de 50
  años.
- El texto de ayuda de "Día de pago" explica para qué sirve.

## Pago mínimo sugerido, estrategia automática y calculadora corregida (2026-11-18)

- **Pago mínimo sugerido:** debajo de "Pago mínimo al mes" el formulario de
  deuda sugiere dos cuotas que se tocan para usarlas: **Mínimo** (terminar
  en 3 años, o antes de la fecha límite si llega primero) y **Más rápido**
  (1 año, o la mitad del plazo si la fecha límite está a un año o menos).
  Se calculan con lo que se debe hoy y el mismo motor de intereses
  (`ResumenDeuda.sugerirCuotas`, `cuotaParaTerminarEn`).
- **Aviso al escribir el pago mínimo** (no bloquea): si no alcanza ni para
  el interés ("nunca se termina: solo el interés es de $X al mes"), si
  termina después de la fecha límite, o, si está bien, en qué mes terminas.
- **Calculadora del pago mínimo corregida** (Deudas y Préstamos): calcula
  con lo que se debe hoy y no con lo prestado, respeta el interés sobre lo
  prestado al inicio (la fórmula de cuota fija de los bancos daba una cuota
  que no alcanzaba) y funciona también sin interés. Ahora dice en qué mes
  terminas.
- **Estrategia "Automática"** (por defecto): Valtiq usa la que menos
  intereses cobra; si cuestan casi lo mismo (≤ $1.000 o < 1 %), bola de
  nieve. Si el usuario elige otra se respeta, y se le dice cuánto ahorraría
  con la recomendada ("Que elija Valtiq" vuelve a Automática).
- **Avisos del plan con cuota sugerida:** a una deuda sin pago mínimo se le
  pone el mínimo o el rápido con un toque; a una deuda que no baja, "Subir
  el mínimo de X a $Y".
- **"Lo del plan" al registrar un pago:** botón con lo que el plan dice
  pagarle este mes (mínimo + extra).
- **Menos texto en el plan:** las explicaciones pasaron a "¿Cómo funciona?".
  Con una sola deuda no se muestra la estrategia (no cambia nada).
- **Respaldo:** la estrategia y el extra del plan ahora viajan en el
  respaldo (`planPago`, opcional; los respaldos viejos siguen sirviendo).
- Arreglo: lo pagado este mes podía descontarse dos veces cuando el pago
  del mes era mayor que lo que faltaba.
- Tests: 470.

## Plan de pago: pantalla nueva (2026-11-17)

- **Primero la respuesta:** en celular, "Libre de deudas en" va arriba,
  luego los avisos y lo de este mes; los controles quedan debajo. En PC,
  controles y gráfica a la izquierda, respuesta a la derecha.
- **Frente a pagar solo los mínimos:** "N meses antes y $X menos en
  intereses" (o "no terminarías nunca") dentro de la tarjeta grande.
- **"Este mes paga":** cuánto pagarle a cada deuda (mínimo, extra o
  mínimo + extra) y el total; si lo de este mes ya está pago, muestra el
  mes siguiente.
- **Avisos con solución:** deuda que no baja y deudas que terminan después
  de su fecha límite, cada uno con el extra que hace falta y un botón
  "Usar $X de extra"; aparte, las de fecha límite ya vencida.
- **Gráfica "Cómo baja tu deuda":** total adeudado mes a mes (dibujada a
  mano, sin paquetes nuevos) con un círculo numerado en el mes en que
  termina cada deuda del orden de pago.
- **Cuál estrategia ahorra:** debajo de las píldoras, "Es la que menos
  intereses te cobra" o "Avalancha te ahorraría $X" con botón "Cambiar".
- **Botones rápidos de extra** (+$50.000, +$100.000, +$200.000) que dicen
  antes de tocarlos cuántos meses antes terminas.
- **Orden de pago:** "No baja" y "después del límite" en rojo; en avalancha,
  "Te cuesta X % al mes de lo que debes" cuando es distinto de la tasa.
- Arreglo: el extra para llegar a tiempo a las fechas límite ahora también
  exige terminar todas las deudas.
- Tests: 452.

## Plan de pago: cálculo corregido y más completo (2026-11-17)

- **Avalancha ordena por lo que cuesta de verdad:** en las deudas con
  interés sobre lo prestado (`saldo_original`) el interés no baja aunque
  falte poco, así que cada peso que se debe cuesta más que la tasa escrita.
  Ahora se ordena por `costoMensualPct` (interés del próximo mes ÷ saldo
  de hoy), no por la tasa.
- **El mes en curso cuenta:** si el pago de este mes todavía no se ha hecho,
  el plan lo descuenta ya (antes empezaba el mes siguiente y todas las
  fechas salían un mes tarde). Lo ya pagado este mes se descuenta de la
  cuota y lo pagado de más, del extra; una deuda que empezó este mes paga
  desde el siguiente. La "Liquidación estimada" del detalle usa la misma
  regla, así que con el mismo pago las dos fechas coinciden.
- **Fecha límite:** el plan marca las deudas que terminarían después de su
  fecha límite y calcula el extra mínimo para llegar a tiempo; las de
  límite ya vencido se marcan aparte.
- **Una deuda que no baja ya no esconde las demás:** las que sí terminan
  conservan su fecha, se dice cuál no termina y el extra mínimo (de a
  $1.000) con el que sí se termina todo.
- **Comparación con pagar solo los mínimos** (sin extra y sin pasar lo que
  se libera a otra deuda): meses e intereses, para mostrar lo que se gana.
- **Lo que hay que pagar este mes** a cada deuda (o el próximo, si lo de
  este mes ya está pago).
- Tests: 449.

## Logo con los colores nuevos, PIN rediseñado y avisos sin emojis (2026-11-17)

- **Logo:** misma forma, colores de la marca: V vino (`#B8304C`) y flecha
  beige (`#EFE7DA`) sobre negro, en vez de los verdes. Cambian el ícono de
  la app, el splash de Android (normal y 12+), el logo del arranque,
  `assets/logo_icono.png`/`logo_horizontal.png`/`splash_icon.png` y el
  nuevo `assets/logo_app.png` (ícono con fondo, para el bloqueo y los
  avisos de Linux).
- **Ícono adaptable (Android 8+):** `mipmap-anydpi-v26/ic_launcher.xml` con
  fondo negro, frente `ic_launcher_frente` y versión `monochrome` para los
  íconos temáticos de Android 13. Antes era un cuadrado fijo que algunos
  launchers metían dentro de un círculo blanco.
- **Bloqueo con PIN:** pantalla nueva con puntos y teclado numérico propio
  (`EntradaPin`), huella en el teclado, sacudida al fallar, entra sola al
  escribir el último número (guarda el largo del PIN) y sigue el tema
  claro/oscuro. Lo mismo al crear, cambiar y desactivar el PIN (antes era
  un diálogo).
- **Avisos:** sin emojis (ni en el celular ni en los correos), un solo
  logo (el redondo de la izquierda, sobre negro; se quitó el ícono repetido
  de la derecha), texto completo al desplegar y primero cuándo vence. El
  correo usa los colores de la app.
- **PIN:** ojito para ver los números que se van escribiendo.
- Tests: 440.

## Widgets de una fila y montos escritos en letras (2026-11-14)

- **Widgets de deudas y préstamos:** ahora son de una sola fila, del mismo
  tamaño que "Anotar gasto" (2×1): ícono en un aro fino, título y total de
  hoy. Ya no llevan nota debajo (no cabe), así que Valtiq deja de guardar
  `{clave}_nota`. Siguen igual los totales precalculados de 90 días y abrir
  la sección al tocarlos. Sin datos de hoy, el título dice "Abre Valtiq
  para verlo".
- **Ancho mínimo sin texto cortado:** en Android 12+ cada widget tiene una
  versión compacta que Android elige sola por debajo de 180 dp
  (`widget_*_compacto.xml`, `vistaSegunAncho` en `ResumenWidgets.kt`):
  "Anotar" en vez de "Anotar gasto" + "café 5000", y en deudas/préstamos
  el nombre corto ("Deudas"/"Préstamos", pequeño) encima del total. En Android 11 o antes, el texto se achica solo
  (autoSize).
- **Montos en letras:** "comida cincuenta mil pesos" ahora se entiende
  ($50.000). `leerGastoRapido` lee números escritos en palabras (treinta y
  cinco mil, mil quinientos, ciento veinte lucas, dos millones quinientos
  mil…). Solo cuentan si son plata clara ("mil"/"millón" o "pesos"/$):
  "dos empanadas 3000" sigue siendo 3000.
- **Anotar gasto:** el "Guardado" se cierra solo a los 3 s (antes 4).
- Tests: 433.

## Widgets que funcionan, anotar más rápido y borrar deudas manteniendo presionado (2026-11-12)

- **Widgets de deudas y préstamos:** no se podían agregar ("no se pudo
  agregar el widget") porque su diseño usaba una `View` suelta, que
  Android no acepta en widgets. Ahora son iguales a la tarjeta de Inicio
  (ícono, título, total y nota) y no muestran números viejos: Valtiq deja
  calculados los totales de hoy y de los próximos 90 días
  (`DashboardService.watchDeudasActivas/PrestamosActivos`, `CuentaActiva`)
  y el widget elige el del día; pasados esos días sin abrir Valtiq, pide
  abrirla en vez de mostrar un monto.
- **Anotar gasto:** widget nuevo (tarjeta con círculo vino y ejemplo) y
  ventana rediseñada (monto grande con la categoría al lado, entrada desde
  abajo, visto animado al guardar). Abre más rápido: Android oscurece el
  fondo al instante y la ventana se dibuja antes de cargar las categorías.
- **Deudas:** mantener presionada una deuda (activa o pagada), o clic
  derecho en PC, la elimina con sus pagos tras confirmar. En Préstamos,
  clic derecho y también los cobrados.
- **Sugerencias de nombres en gastos fijos y del día a día** (sin bancos ni
  financieras, `esGrupoDeGasto`); en el día a día ponen la categoría.
- Tests: 428.

## Migración v15: categorías editables, widgets y anotar en una línea (2026-11-12)

- **Base de datos (schemaVersion 15):** tabla `Categorias` (nombre, ícono,
  color, orden) sembrada con las de fábrica y las que ya usaban los gastos;
  `Recordatorios.diaOriginal`; `PRAGMA busy_timeout`. Pruebas de migración
  v13→v15 y v14→v15.
- **Categorías editables** (Ajustes → Presupuestos): crear, cambiar nombre,
  ícono y color, y tope mensual en una sola ventana. Renombrar cambia
  también sus gastos y su presupuesto. Borrar explica antes todo lo que se
  pierde (gastos de todos los meses y su límite; no hay papelera), ofrece
  pasar los gastos a "Otros" y después dice lo que se borró. "Otros" no se
  puede borrar ni renombrar. El formulario de gasto usa las categorías
  actuales.
- **Recordatorios mensuales:** recuerdan el día elegido; un 31 que pasa por
  febrero vuelve a 31 (antes se quedaba en 28).
- **Respaldo:** formato 2, con las categorías. Los respaldos viejos se
  siguen leyendo (arman las de fábrica más las que usen sus gastos).
  "Borrar todo" deja las categorías de fábrica.
- **Widgets de Android:** "Anotar gasto", "Deudas activas" y "Préstamos
  activos" (`home_widget`). El de anotar abre una ventana encima de la
  pantalla de inicio, sin PIN: un renglón ("café 5mil"), categoría
  propuesta, Guardar; "Deshacer" y "Anotar otro"; aviso si se pasa el
  presupuesto. Los de resumen abren la sección al tocarlos.
- **Escribir en una línea:** `leerGastoRapido` entiende 5000, 5.000, 5mil,
  5k, 5 lucas, 2,5 mil, 15 mil 500, 1 millón, 2 palos… La categoría se
  aprende del historial; la primera vez la sugiere la lista de nombres.
- **Lista de nombres conocidos** (~550, sin logos) con sugerencias en el
  nombre de la deuda, que además ponen el tipo solo.
- **Inicio:** el saludo con un nombre largo pasa al renglón de abajo en vez
  de cortarse con "…" (`EncabezadoPantalla.multilinea`).
- Tests: 423.

## Celular: barra de secciones flotante (2026-11-12)

- **Barra inferior nueva** (`BarraInferior`): píldora flotante separada de
  los bordes, con sombra; la sección elegida lleva fondo tenue del color de
  marca e ícono relleno; insignia con los recordatorios pendientes (antes
  solo la tenía el menú de PC). Reemplaza al `BottomNavigationBar` de
  Material. "Recordatorios" se rotula "Avisos" en la barra.
- **Inicio en celular:** cabecera con logo + "Valtiq", el ojo de ocultar
  montos y la foto de perfil, que abre Ajustes (antes un engranaje).
- `ShellScreen`: un solo `StreamBuilder` de recordatorios para el menú de
  PC y la barra del celular.
- Las demás pantallas ya compartían el estilo nuevo en celular; no cambió
  ninguna lógica.
- Tests: 367 (5 nuevos en `test/screens/celular_test.dart`).

## Ajustes por dentro con el estilo nuevo (2026-11-12)

- Piezas comunes en `lib/screens/config/ajustes_widgets.dart`:
  `PaginaAjustes`, `TarjetaFilas`, `FilaAjuste`, `AvisoDiscreto`.
- **Seguridad:** una sola tarjeta con filas; "Bloquear después de" pasa de
  lista desplegable a píldoras.
- **Presupuestos:** una sola tarjeta con todas las categorías; las que
  tienen límite muestran una barra con lo gastado este mes ("Llevas …" o
  "Superado por …"); arriba, "N categorías con límite".
- **Copia de seguridad:** Exportar e Importar son filas de la tarjeta "Tus
  datos"; "Borrar todo" va aparte en "Zona de cuidado" con botón de
  contorno (el rojo fuerte queda para la confirmación).
- **Recordatorios por correo:** mismo diseño que los demás formularios
  (nombre encima del campo, campos en dos columnas en PC); el proveedor
  (Gmail, Outlook, Yahoo) se elige con píldoras; el interruptor de activar
  va arriba; aviso de Gmail discreto.
- **Notificaciones:** la hora del recordatorio diario va en una píldora;
  "Si no te llegan los avisos" sigue siempre a la vista, ahora como lista
  de consejos con ícono y título (`ConsejosNotificaciones`).
- **Perfil:** foto a la izquierda con los botones al lado (centrado en
  celular), nombre y apellido con la etiqueta encima y vista previa del
  saludo de Inicio mientras se escribe.
- **Cómo funciona:** las preguntas van agrupadas en tres tarjetas
  ("Deudas, préstamos e interés", "Ingresos y gastos", "Recordatorios,
  seguridad y tus datos").
- **Acerca de:** logo y versión sin tarjeta; enlaces y privacidad como
  filas.
- La lógica no cambió.
- Tests: 362 (6 nuevos en `test/screens/config/ajustes_secciones_test.dart`).

## Retoques tras la revisión completa (2026-11-12)

- **Detalle de préstamo y de deuda → "Más información":** las filas de
  interés ("Interés acumulado", "Total con interés" y, en préstamos, "Sin
  interés debería" y "Diferencia por interés") solo salen si el registro
  tiene interés. Sin interés valían cero o repetían el monto y confundían.
- **Finanzas:** el menú de tres puntos de cada fila (ingresos, gastos fijos
  y día a día) es más ancho (mínimo 180 px).
- **Plan de pago:** el aviso de deudas sin pago mínimo ya no va en rojo; se
  ve como una tarjeta más, con el ícono en el color de marca.
- **Formulario de deuda:** el resaltado del pago mínimo (al llegar desde
  el Plan de pago) es un solo velo neutro; antes eran dos capas en vino.
- La lógica no cambió.
- Tests: 356 (1 nuevo en `test/screens/prestamos/`).

## Recordatorios con el estilo nuevo (2026-11-11)

- **Recordatorios:** encabezado con "N pendientes" (misma cuenta que la
  insignia del menú) y botón "Nuevo recordatorio"; pestañas Activos /
  Inactivos (antes un botón "Ver inactivos"); cada recordatorio en una
  tarjeta con recuadro de día y mes (aro rojo si está vencido, vino si ya
  está cerca), etiqueta con cuánto falta, detalle y hora. "Vaciar
  inactivos" va en la fila de las pestañas, a la derecha. Un solo stream
  para las dos pestañas.
- **Formulario de recordatorio:** mismo diseño que los demás
  (`PaginaFormulario`); tipo de aviso, frecuencia y "vincular con" pasan
  de listas desplegables a píldoras.
- `BotonLimpiarHistorial` acepta `texto`.
- La lógica no cambió.
- Tests: 355 (3 nuevos, `test/screens/recordatorios/`).

## Finanzas con el estilo nuevo, detalle de préstamo en panel y ajustes (2026-11-11)

- **Finanzas:** encabezado con el mes y botón de crear que cambia con la
  pestaña (ya no hay botón flotante); pestañas en píldora; totales sueltos
  arriba; cada lista en una sola tarjeta con filas (ícono, nombre, detalle,
  monto, menú). Día a día: selector de mes en píldora y tarjeta "Por
  categoría". La lógica no cambió: ingresos, gastos fijos y día a día
  siguen separados.
- **Formularios de ingreso, gasto fijo y gasto del día a día:** mismo
  diseño que deuda y préstamo (`PaginaFormulario`, nombre encima del campo,
  frecuencia con píldoras).
- **Préstamos:** el detalle ahora es un panel a la derecha en PC, igual que
  en Deudas (`PrestamoDetalleContenido`); en celular sigue siendo página.
  Lo que eran las tarjetas "Resumen" e "Información" va plegado en "Más
  información". Nuevo `prestamo_widgets.dart`.
- **Limpiar historial:** pasa a la fila de las pestañas, a la derecha (en
  Deudas → Pagadas y Préstamos → Cobrados); en celular es solo el ícono.
- **Plan de pago:** "Poner pago mínimo a …" abre el formulario, baja hasta
  el campo, lo resalta un momento y deja el cursor ahí
  (`DeudaForm.irAPagoMinimo`).
- Docs: README al día (tema, menú, plan de pago, borrar todo); PRIVACY con
  "Borrar todo" y "Limpiar historial".
- Tests: 352 (6 nuevos).

## Préstamos con el estilo nuevo, "Limpiar historial" y aviso en el Plan de pago (2026-11-11)

- **Préstamos:** pantalla nueva con pestañas "Por cobrar" / "Cobrados"
  (antes un botón "Ver pagados"), encabezado con "N por cobrar", totales
  "Te deben" y "Personas", tarjetas en cuadrícula (iniciales, vencimiento,
  saldo grande, barra, botón "Registrar abono") y Cobrados en una sola
  tarjeta con filas. Un solo stream para ambas pestañas.
- **Registrar abono** ahora es compartido (`prestamos/registrar_abono.dart`:
  `registrarAbonoPrestamo` + `RegistrarAbonoDialog`): se usa desde la
  tarjeta y desde el detalle, con atajos "Mitad" y "Todo". La lógica es la
  misma de antes (tope en el saldo, pasa solo a cobrados al quedar en cero).
- **Detalle de préstamo:** columna centrada, saldo grande con barra y botón,
  resumen, "¿Cómo se calculó?", pagos e información.
- **Formulario de préstamo:** mismo diseño que el de deuda
  (`PaginaFormulario`, nombre del campo encima, píldoras).
- **Limpiar historial:** en Deudas → Pagadas y en Préstamos → Cobrados.
  Pide confirmación y elimina todas las pagadas/cobrados con sus pagos
  (`DeudasDao.deleteDeudasPagadas`, `PrestamosDao.deletePrestamosPagados`).
- **Plan de pago:** aviso arriba cuando hay deudas sin pago mínimo, con un
  botón por deuda que abre su formulario.
- **Menú de arriba:** sin engranaje; a Ajustes se entra tocando la foto (se
  marca con un aro estando en Ajustes). El selector de Ajustes va centrado.
- **Respaldo:** al importar, un monto fuera de rango se deja en el máximo
  permitido (respaldos hechos antes del tope de 12 dígitos).
- `utils/confirmar.dart`: ventana de confirmación con el estilo nuevo.
- Tests: 346 (9 nuevos).

## Inicio con el estilo nuevo, topes de montos y tasas, "Borrar todo", menú arriba (2026-11-11)

- **Fix — montos gigantes:** un monto de más de 18 dígitos no cabe en un
  entero de 64 bits; `parseCOP` lo "aplastaba" a 9.223.372.036.854.775.807
  y las sumas siguientes se desbordaban (totales absurdos, saldo en cero).
  Ahora hay tope de 12 dígitos (`maxMonto` = 999.999.999.999):
  `CopInputFormatter` no deja escribir ni pegar más y `parseCOP` devuelve
  `null` por encima. Aplica a todos los campos de dinero.
- **Fix — resultados de interés:** `InteresCalculator.aPesos` acota
  cualquier resultado a ±9e15 antes de redondear (interés compuesto con
  tasas disparatadas ya no desborda ni revienta con infinito). Tasa máxima:
  500% (`utils/tasa_input.dart`: `validarTasa`, `parseTasa`).
- **Fix — tasa sin tipo de interés:** con tasa > 0 y tipo "ninguno" el
  interés no se calculaba y la deuda quedaba como "sin interés" sin avisar.
  Ahora, en deudas y préstamos, con tasa es obligatorio elegir mensual o
  anual ("Ninguno" ya no es una opción cuando hay tasa).
- El campo de tasa arranca vacío (antes traía un "0" que había que borrar).
- **Bordes más sutiles:** `divisorOscuro` #5A5551 → #322E2C, `divisorClaro`
  #D6CAB8 → #DCD2C2.
- **`SelectorPildoras`:** siempre una sola línea; si no cabe, se desliza
  dentro de la pista (también arrastrando con el ratón). Antes, en PC, las
  secciones de Ajustes se partían en dos líneas disparejas. Ajustes en PC:
  encabezado nuevo, pestañas sin ícono y contenido alineado con el título.
- **Borrar todo** (Ajustes → Copia de seguridad): `BorradoService.borrarTodo`
  vacía todas las tablas, borra la foto, limpia todas las preferencias
  (perfil, tema, PIN, avisos) y cancela los avisos programados. Pide
  escribir BORRAR y, si hay bloqueo, el PIN; ofrece guardar una copia antes.
- **Menú arriba o a la izquierda** (Ajustes → Apariencia, solo en pantallas
  de 900 px o más): `menuSuperiorNotifier` (`utils/preferencia_menu.dart`),
  `BarraSuperior` en `barra_lateral.dart`; `ShellScreen` usa un `Flex` para
  que cambiar la posición no desmonte la pantalla abierta.
- **Inicio:** encabezado (fecha + saludo) también en celular; tarjetas de
  totales con cifra grande y nota; ancho máximo de contenido; títulos y
  rellenos de las tarjetas al estilo nuevo. Mismos datos que antes.
- Tests: 337 (8 nuevos).

## Estilo nuevo (base) + Deudas y su formulario con ese estilo (2026-11-11)

Primer paso de aplicar el diseño de la plantilla de PC. Solo cambia el
aspecto: colores, letras y lógica quedan igual.

- **Base (toda la app, vía `AppTheme`):** tarjetas con esquinas de 24 px y
  borde de 1 px (antes 12 px y 1,5 px); botones, etiquetas y avisos en forma
  de píldora; campos de texto con fondo propio, borde fino y esquinas de
  14 px; ventanas con esquinas de 28 px. Medidas en `AppSpacing`
  (`radiusTarjeta`, `radiusCampo`, `radiusRecuadro`, `radiusDialogo`,
  `borde`, `anchoContenido`).
- **`ValtiqColores.relieve` y `.acentoSuave`:** tonos derivados (no colores
  nuevos) para lo que va dentro de una tarjeta: campos, recuadros, pistas.
- **Componentes nuevos:** `EncabezadoPantalla`, `TextoKicker`, `BotonCrear`
  (`utils/encabezado_pantalla.dart`); `GrupoPildoras` (opciones a la vista
  en vez de lista desplegable); `PaginaFormulario`, `CampoEtiquetado`,
  `FilaCampos` (`utils/form_widgets.dart`).
- **`SelectorPildoras`:** ahora es una pista redondeada con las pestañas
  dentro; la elegida va rellena con el color del texto.
- **Barras de avance:** 6 px, pista gris en vez de teñida.
- **Deudas:** encabezado con rótulo + título grande y botón "Nueva deuda";
  los tres totales van sueltos (sin tarjeta); tarjetas más amplias con el
  saldo grande; Pagadas en una sola tarjeta con filas; panel de detalle de
  440 px con recuadros sin borde y botón "Ver en plan"; Plan de pago en dos
  columnas (lo que se elige a la izquierda, la respuesta a la derecha);
  "Registrar pago" con título a la izquierda y botones a la derecha.
- **Formulario de deuda:** título grande, nombre de cada campo encima, dos
  campos por fila en PC, tipo de interés y modalidad con píldoras.
- Los demás formularios heredan tarjetas, campos, fechas y botón de guardar
  nuevos; su reorganización completa llega con cada pantalla.
- Tests: 329 (3 nuevos en `test/screens/deudas/deuda_form_test.dart`).

## Deudas rediseñada: pestañas, tarjetas, plan de pago (2026-11-11) — v1.9.0+10, schemaVersion 14

- **schemaVersion 13 → 14:** `Deudas` gana `descripcion`, `tipo` y `diaPago`.
  Test `test/db/migration_v14_test.dart`; los respaldos anteriores se siguen
  importando.
- **Pantalla de Deudas** con tres pestañas (Activas, Plan de pago, Pagadas) y
  "N activas" bajo el título.
  - Activas: total de las deudas, pagos mínimos al mes y % pagado del total;
    tarjetas en cuadrícula (hasta 3 por fila) con imagen, nombre,
    descripción, tasa, saldo, barra de avance, "N% de $total" y "Vence".
  - Detalle: en PC se abre como panel a la derecha; en celular, como página.
    Cuatro recuadros (tasa, pago mínimo, próximo pago, liquidación estimada),
    pagos recientes y botón "Registrar pago". Editar/eliminar/marcar pagada
    están en el encabezado del detalle.
  - Liquidación estimada: se calcula con lo que la persona viene pagando
    (promedio de los últimos meses completos); pagar de más la adelanta,
    pagar de menos o saltarse un mes la atrasa.
  - "Registrar pago": ventana pequeña centrada, monto solo con dígitos, sin
    pasar del saldo, y atajos "Mínimo" y "Liquidar".
  - Plan de pago: estrategias avalancha y bola de nieve, extra al mes, fecha
    libre de deudas, intereses totales (con comparación entre estrategias) y
    orden de pago.
  - Pagadas: nombre, "descripción · Liquidada mes año" y lo pagado.
- Lógica nueva en `services/deudas_calculos.dart` (30 tests).
- **Inicio:** el saludo cambia con la hora ("Buenos días / Buenas tardes /
  Buenas noches, nombre"). Solo el nombre, sin apellido.
- **Ajustes:** nuevo orden de secciones (Perfil, Apariencia, Notificaciones,
  Presupuestos, Seguridad, Copia de seguridad, Cómo funciona, Correo, Acerca
  de). Títulos de tarjeta unificados a 16 px en negrita (`FormSection`,
  "Privacidad", "Presets rápidos") y títulos de "Cómo funciona" a 16 px.
  Corregida una ruta vieja en el aviso de la copia de seguridad.
- **Categorías de gasto nuevas** (gastos y presupuestos): Carro, Moto,
  Mascotas, Servicios públicos, Restaurantes, Cuidado personal, Tecnología,
  Viajes, Suscripciones. Los colores de las existentes no cambiaron.
- **Tema oscuro:** tarjetas más oscuras (`#1A1716` → `#121010`).
- `SelectorPildoras` (`utils/selector_pildoras.dart`): el selector de Ajustes
  pasa a ser un widget compartido; Deudas lo usa para sus pestañas.

## Rediseño de PC: menú lateral, Inicio nuevo, Ajustes con secciones y Perfil (2026-11-11)

- **Menú lateral (ventanas ≥ 900 px):** `screens/barra_lateral.dart`. Logo y
  nombre arriba, las cinco secciones una debajo de otra (texto, con un bloque
  detrás de la actual), insignia con los recordatorios pendientes, y al fondo
  Ajustes y el perfil. `ShellScreen` elige menú lateral o barra inferior según
  el ancho y conserva el estado de las pestañas al cruzar ese límite.
- **Inicio en PC:** fecha de hoy (`formatFechaEncabezado`, se actualiza a
  medianoche), saludo con el nombre del perfil, botón "Ocultar montos", cuatro
  tarjetas de resumen en una fila (sin la de "día a día") y el resto en dos
  columnas. En celular se conserva el diseño anterior, con un ícono de ojo
  para ocultar montos.
- **Ocultar montos:** `formatMonto` / `montosOcultosNotifier` en
  `utils/format.dart`; aplica a los montos de Inicio y se guarda en
  `SharedPreferences` (`valtiq_ocultar_montos`).
- **Ajustes:** una sola pantalla con selector de secciones (Perfil,
  Apariencia, Notificaciones, Seguridad, Copia de seguridad, Presupuestos,
  Cómo funciona, Correo, Acerca de) en vez de una página por opción. En PC va
  dentro del área de contenido; en celular se abre desde Inicio. Las pantallas
  de configuración usan `barraAjustes()` para no dibujar su barra de título
  cuando van embebidas.
- **Perfil:** `services/perfil_service.dart` + `screens/config/perfil_screen.dart`.
  Foto redonda (elegida con `file_selector`, se copia a la carpeta privada de
  la app), nombre y apellido. Se guarda en `SharedPreferences`; no viaja en la
  copia de seguridad.

## Notificaciones programadas: llegan con la app cerrada (2026-11-10)

- Android: los recordatorios se programan en el sistema (`zonedSchedule`) a
  la hora elegida (`horaAviso`/`minutoAviso`, que antes se guardaba pero no se
  usaba). Suenan con Valtiq cerrado y se reprograman tras reiniciar o encender
  el celular (`RECEIVE_BOOT_COMPLETED` + receptores del plugin).
- Nuevo `NotificationPlanner` (función pura, con tests) y
  `NotificationService.sincronizar()` / `replanificar()` /
  `observarCambios()`. `timezone` pasa a dependencia directa (ya era
  transitiva).
- Nueva pantalla Configuración → Notificaciones: estado del permiso, "Avisar
  a la hora exacta" (permiso opcional `SCHEDULE_EXACT_ALARM`, con caída al
  modo aproximado), recordatorio diario opcional para anotar gastos y ayuda
  si no llegan los avisos.
- En Android, abrir la app antes de la hora elegida ya no adelanta el aviso.
- El formulario de recordatorio ahora muestra y deja elegir la **hora del
  aviso** (antes quedaba fija en 12:00 sin que el usuario la viera); la lista
  de recordatorios también la muestra. Cambiar la hora reinicia la marca de
  "ya avisado".
- Nuevo selector de hora propio (`utils/selector_hora.dart`): botones para
  hora, minutos y a. m. / p. m., siempre en formato de 12 horas. Reemplaza al
  reloj circular de Material.
- Sin cambios en Linux/Windows (aviso al abrir o volver) ni en los correos.
- Visual: el vino del tema oscuro para texto/íconos pasa de `#C25A70` (se
  veía salmón) a `#B8304C`; los controles seleccionados (Finanzas,
  interruptores) se rellenan con el vino profundo; el monto de cada barra de
  categoría va anclado al borde derecho; las vistas previas de Apariencia
  aprovechan el ancho y alto de la pantalla.

## Fixes de fechas, recordatorios y bloqueo + ajuste de paleta y Apariencia (2026-11-10)

**Bugs corregidos:**
- Una deuda saldada automáticamente con un abono guardaba `fechaPagoReal`
  como instante crudo (`DateTime.now()`); de noche en UTC-5 se leía como el
  día siguiente y la deuda pagada mostraba un día de interés de más. Ahora se
  normaliza a fecha civil, igual que préstamos y el botón manual.
- Los recordatorios mensuales de día 29/30/31 se desbordaban al mes
  siguiente al reprogramarse (31 ene → 3 mar) y quedaban corridos para
  siempre. Nuevo `sumarMesesCivil` en `utils/fecha_civil.dart` (ajusta al
  último día del mes).
- `revisarRecordatorios()` solo corría al arrancar; ahora `ShellScreen`
  también lo llama al volver a primer plano (con guarda contra corridas
  simultáneas).
- En Linux/Windows la app nunca se volvía a bloquear: `AppLockOverlay` solo
  escuchaba `paused` (exclusivo de Android/iOS). Ahora también `hidden`.
- Si la app quedaba abierta al cambiar de mes, los totales "de este mes"
  seguían en el mes anterior; `ShellScreen` remonta las pestañas y desactiva
  los ingresos únicos vencidos al volver.

**Diseño:**
- Tarjetas: gris carbón con borde beige apagado en oscuro (`#1A1716` /
  `#5A5551`), blanco hueso en claro (`#F4F0E8`); borde de 1,5 px, sin sombra
  ni tinte. Texto del tema oscuro y texto sobre vino
  en beige `#EFE7DA` (sin blancos); texto del tema claro en negro puro.
- Apariencia: selector con vista previa de cada tema (Sistema/Claro/Oscuro),
  en forma de celular o de ventana de PC según el ancho.

- Finanzas → Día a día: total, barras por categoría y lista de gastos ahora
  se desplazan juntos en una sola lista (antes las barras quedaban fijas y,
  con varias categorías, la lista no tenía espacio para bajar). El resumen
  muestra las 3 categorías más grandes y el resto se despliega con un botón.
- `BarraCategoria`: el monto va junto al nombre de la categoría (izquierda)
  en vez de pegado al borde derecho.

Pendiente conocido: `Recordatorios.horaAviso`/`minutoAviso` se guardan pero
todavía no se usan (llegan con las notificaciones programadas).

## Datos fuera de las copias automáticas de Android 12+ (2026-10-24)

`allowBackup="false"` no garantiza bloquear la transferencia directa entre
celulares en Android 12+. Se agregó `res/xml/data_extraction_rules.xml`
(excluye root/device_root/external de cloud-backup y device-transfer),
referenciado desde `AndroidManifest.xml`, y la sección "Copias automáticas de
Android" en `docs/PRIVACY.md`.

## Fuentes incluidas en la app, sin descargas de internet (2026-11-09)

**Problema:** `google_fonts` descargaba Inter y JetBrains Mono desde los
servidores de Google la primera vez que la app se abría. Eso contradecía la
política de privacidad ("sin SMTP no hay conexiones de red"), exponía la IP del
usuario a Google y podía bloquear la publicación en F-Droid.

**Cambio:**
- Se incluyen Manrope (texto) y JetBrains Mono (montos) en `assets/fonts/`,
  en los pesos 400/500/600/700, con su `OFL.txt`. Manrope se distribuye como
  fuente variable; se generaron las 4 instancias estáticas con `fonttools`.
- `lib/theme/app_typography.dart` usa `fontFamily` en vez de `GoogleFonts`.
- Se elimina la dependencia `google_fonts`.
- El texto pasa de Inter a Manrope (cambio visual leve).

## Fix: préstamos/deudas pagados seguían acumulando interés después de pagados (2026-09-09) — v1.8.0+9, schemaVersion 13

**Bug real:** ninguna de las pantallas que muestran interés (`deuda_detalle.dart`,
`prestamo_detalle.dart`, y las tarjetas de lista en `deudas_screen.dart`/
`prestamos_screen.dart`) pasaba `fechaFin` a `InteresCalculator` — que por
defecto calcula siempre hasta HOY. Resultado: una deuda o préstamo ya
marcado como pagado seguía mostrando el interés (y el "total con interés")
creciendo indefinidamente cada vez que se abría, mucho después de haberse
saldado. `Deudas.fechaPagoReal` ya existía y se guardaba correctamente al
marcar como pagada, pero nunca se leía de vuelta hacia el motor de interés.

**Fix:**
- Nueva columna `Prestamos.fechaPagoReal` (schemaVersion 12→13) — `Prestamos`
  no tenía ningún campo para registrar cuándo se pagó, a diferencia de
  `Deudas`. `PrestamosDao.marcarComoPagado` ahora recibe la fecha (igual que
  `DeudasDao.marcarComoPagada`) y `reactivarPrestamo` la limpia a `null`.
- Las 4 pantallas que llaman a `InteresCalculator` para una deuda/préstamo ya
  pagado ahora pasan `fechaFin: fechaCivilGuardada(x.fechaPagoReal!)`,
  congelando el cálculo en la fecha real de pago en vez de seguir hasta hoy.
- Instalaciones existentes: los préstamos ya marcados "pagado" bajo el
  schema viejo quedan con `fechaPagoReal = null` (sin fecha de pago
  registrada) hasta que el usuario los reactive y los vuelva a marcar como
  pagados — no hay forma de reconstruir esa fecha retroactivamente.
- Tests nuevos: `test/db/migration_v13_test.dart` (round-trip v12→v13) y un
  caso en `test/db/prestamos_dao_test.dart` que verifica que
  `marcarComoPagado`/`reactivarPrestamo` guardan y limpian `fechaPagoReal`.

## Fix: fecha corrida un día en "¿Cómo se calculó?" (2026-09-07) — v1.7.0+8

Sin cambio de schema (sigue en 12).

**Bug real reportado por el usuario:** una deuda creada desde el
01/09/2026 mostraba "del 31/08/2026" al abrir "¿Cómo se calculó?" —
mismo mecanismo que el fix de fechas al editar (ver abajo), pero en un
lugar nuevo: `InteresCalculator.desglosePrestamo(...)` guardaba
`fechaInicio`/`fechaFin` de cada `TramoInteres` con el `DateTime`
crudo tal como lo recibía (directo de `deuda.fechaPrestamo` o de
`AbonoInteres.fecha`, ambos "locales" según drift aunque representen
medianoche UTC), sin pasar por el helper interno `_diaCivil()` que el
resto de la clase sí usa para el cálculo numérico. El monto de interés
mostrado ya era correcto (esos helpers internos sí normalizan antes de
calcular) — solo las fechas de metadata para mostrar en pantalla
quedaban sin normalizar. Fix: `_diaCivil()` envuelve `fechaInicio`/
`fechaFin` en los dos lugares donde se construye un `TramoInteres`
(`desglosePrestamo` y `_procesarSaldoInsoluto`). Agregados 2 tests de
regresión en `test/services/interes_calculator_test.dart` que
simulan una fecha "cruda tipo drift" y confirman que ya no se corre un
día (verificados fallando antes del fix y pasando después, en un
entorno con huso UTC-5).

## Transparencia del cálculo de interés, guía en la app y fixes de UI (2026-09-06 a 2026-09-07) — v1.7.0+8

Sin cambio de schema (sigue en 12).

**Fixes de UI en formularios de deuda/préstamo y pantalla de bloqueo**
(`afee1cd`): los `DropdownButtonFormField` de los 6 formularios
principales (deuda, préstamo, gasto fijo, gasto variable, ingreso,
recordatorio) no tenían `isExpanded: true`, así que un valor largo
desbordaba el ancho del campo — se agregó junto con `borderRadius`
para que el menú desplegado tenga esquinas redondeadas como el resto
de la UI. El campo de PIN en `lock_screen.dart` no tenía `fillColor`,
así que en tema claro el texto y los puntos quedaban invisibles sobre
fondo blanco. La etiqueta "Vence: `<fecha>`" de una deuda vencida
ahora cambia a "Venció: `<fecha>`" (antes seguía diciendo "Vence"
incluso pasada la fecha límite, aunque el color del badge sí
cambiaba). El botón "Calcular cuota fija sugerida" pasó de
`TextButton` a `OutlinedButton` para verse como un botón real. La
cuota fija sugerida ahora se redondea a la centena de peso más
cercana (`_redondearACentena` en `InteresCalculator`) — antes
sugería cifras con sueltos de $1-$99, poco realistas como cuota
pactada.

**Corrección de fechas al editar** (`c7e634e`): abrir "Editar" en una
deuda, préstamo, ingreso, gasto variable o recordatorio corría la
fecha mostrada un día hacia atrás en husos horarios negativos (ej.
UTC-5, Bogotá) — reportado como "pongo 1 de enero y al editar aparece
31 de diciembre". Causa: los 5 formularios leían
`d?.fechaPrestamo`/`fecha`/`fechaAlerta` directo del registro cargado
de la base de datos en `initState()`, sin pasar por
`fechaCivilGuardada()` — violando la regla ya documentada en
ARCHITECTURE.md ("Fechas de negocio vs. timestamps de auditoría"). Las
pantallas de detalle nunca tuvieron este bug porque sí usaban
`fechaCivilGuardada()` al mostrar; los formularios de edición se
saltaban ese paso al precargar el estado. Fix en los 5 formularios
(`deuda_form.dart`, `prestamo_form.dart`, `gasto_variable_form.dart`,
`ingreso_form.dart`, `recordatorio_form.dart`).

**Transparencia del cálculo de interés + guía "Cómo funciona Valtiq"**
(`03a2431`): motivado porque un usuario probando la app no tenía forma
de saber que Valtiq prorratea con meses de 30 días fijos (no los días
reales del mes calendario) sin leer el código fuente. Nueva pantalla
`como_funciona_screen.dart` (Ajustes → "Cómo funciona Valtiq") con FAQ
en lenguaje simple sobre interés simple/compuesto, saldo original vs.
insoluto, prorrateo de ingresos/gastos, recordatorios, PIN y dónde se
guardan los datos. Nueva tarjeta expandible "¿Cómo se calculó?"
(`InteresDesgloseCard` en `utils/form_widgets.dart`) en
`deuda_detalle.dart`/`prestamo_detalle.dart` — solo visible si hay
tasa de interés > 0 — que muestra el desglose real tramo por tramo del
interés acumulado (fecha, fórmula, meses completos + días, y la
división por los 30 días de convención), para que el usuario pueda
auditar el número en vez de solo confiar en él. Ver ARCHITECTURE.md
("Desglose auditable del interés") para el detalle técnico de
`TramoInteres`/`desglosePrestamo`.

## Auditoría continuada: errores/UX, dependencias, migración v1, dashboard testeable, velocidad de arranque (2026-09-03 a 2026-09-05) — v1.7.0+8

Sin cambio de schema (sigue en 12) — ninguno de estos commits agregó
columnas nuevas, así que no hubo bump de versión.

**Manejo de errores y UX** (`d9e7da3`): de los 3 `StreamBuilder` que
una auditoría anterior marcaba sin `snapshot.hasError`
(`deuda_detalle.dart`, `prestamo_detalle.dart`,
`presupuestos_screen.dart`), solo `presupuestos_screen.dart` seguía
sin manejarlo — corregido mostrando el error con el helper
`mostrarAlerta` ya existente (`lib/utils/notificaciones.dart`), en vez
de un SnackBar improvisado. Los 5 `catch (_) {}` silenciosos de
`notification_service.dart` ahora hacen `debugPrint` del error real
antes de continuar (diagnóstico interno, sin cambiar el comportamiento
de no interrumpir el flujo de notificaciones).

**Dependencias** (`f659df0`): `flutter pub upgrade` (18 dependencias
transitivas dentro de las restricciones ya declaradas) y
`flutter_lints` `^5.0.0`→`^6.0.0`. `google_fonts`,
`flutter_local_notifications` y `package_info_plus` quedan sin tocar
por decisión explícita: los dos primeros exigen Flutter 3.38+/Dart
3.10+ (el instalado es 3.32.1/Dart 3.8.1), y `package_info_plus`
exige un bump de AGP/Gradle/Kotlin que afecta todo el toolchain
Android — ninguno es un problema del paquete en sí.

**Migración de cadena completa v1→v12 + 2 bugs de crash reales**
(`178eab7`): `test/db/migration_v1_test.dart` reconstruye el schema
real de schemaVersion 1 (antes de `ConfigSmtps`/`PagosDeuda`/
`GastosVariables`/`PresupuestosCategorias`) para una instalación que
nunca se actualizó desde el día 1. Escribir este test destapó 2 bugs
nunca antes ejercitados:

- El bloque `from < 3` migraba la columna `contrasena` (texto plano,
  real en v2) asumiendo que la tabla ya existía con ese schema viejo
  — pero para `from < 2`, `configSmtps` se acababa de crear en el
  MISMO upgrade con el schema actual (sin `contrasena`), y SQLite
  tiraba `no such column: contrasena` (crash real).
- El bloque `from < 4` tenía el problema al revés: `addColumn` sobre
  una columna que, para `from < 2`, ya existía desde la creación
  fresca — `duplicate column name`.
- Fix: ambos bloques ahora corren solo `if (from >= 2)`, mismo patrón
  que el `if (from >= 11)` ya existente para `tipoAmortizacion`.

También se agregó `test/services/notification_service_test.dart` (5
tests) cubriendo la deduplicación de `revisarRecordatorios()` por
`frecuenciaAviso`, con un fake mínimo de
`FlutterLocalNotificationsPlatform` para no depender de un plugin real
en el entorno de test.

**`DashboardService` nuevo** (`0d282ac`): `dashboard_screen.dart` bajó
de ~1200 a ~340 líneas. Las agregaciones (joins de deudas/préstamos
con `InteresCalculator`, combine-latest manual de ingresos/gastos
fijos/gastos variables) se movieron a
`lib/services/dashboard_service.dart`, testeable sin levantar
widgets. Los 3 widgets grandes que ya vivían como clases privadas
(`_BalanceDonut`, `_ComparativoCategorias`, `_PresupuestosCard`) ahora
son públicos y viven en `lib/screens/dashboard/widgets/`. Refactor
puro, sin cambio de comportamiento.

**Velocidad de arranque** (`e9a8bea`): medido con instrumentación
temporal que `SplashScreen` tenía un `Timer` fijo de 2 segundos en
CADA apertura de la app, sin depender de ningún trabajo real (todo el
async de `main()` ya termina antes de que esa pantalla se pinte) —
bajado a 500ms. En Android, `NotificationService.init()` llamaba a
`requestNotificationsPermission()` ANTES de `runApp()`, y ese método
espera la respuesta real del diálogo nativo de permisos (Android
13+): el primer frame de la app quedaba bloqueado hasta que el
usuario decidiera. Separado en
`NotificationService.solicitarPermisoNotificaciones()`, llamado sin
esperar después de `runApp()`. Las cards de resumen del dashboard
mostraban literalmente "$0" mientras cargaban su primer valor (sin
chequear `hasData`) — ahora muestran un `CircularProgressIndicator`
chico en su lugar.

## Bloqueo PIN/biometría, ingresos variables, fix de corrupción en migraciones (2026-09-01 a 2026-09-02) — v1.7.0+8

Sin cambio de schema (sigue en 12) — ninguno de estos commits agregó
columnas nuevas, así que no hubo bump de versión.

**Bloqueo de la app con PIN/biometría:** opt-in desde Ajustes →
Seguridad, desactivado por defecto. `AppLockService`
(`lib/services/app_lock_service.dart`) guarda todo en
`shared_preferences`: PIN con hash+salt (10.000 rondas de SHA-256,
nunca en texto plano, corrido en un isolate vía `compute()`),
`usaBiometria`, `timeoutReloqueo`. Biometría vía `local_auth` (`^2.3.0`
— la 3.x pide Dart SDK `^3.9.0`, el proyecto está en `^3.8.1`) en
Android/iOS/Windows; sin soporte oficial en Linux, descartado antes de
tocar el plugin. `AppLockOverlay` se monta vía `MaterialApp.builder`
para cubrir cualquier pantalla sin importar la profundidad de
navegación, con timeout configurable (Inmediato/30s/1min/5min/15min)
al volver de segundo plano. Android requirió pasar `MainActivity` de
`FlutterActivity` a `FlutterFragmentActivity` (el `BiometricPrompt`
nativo necesita una `FragmentActivity`) más el permiso
`android.permission.USE_BIOMETRIC`. Es solo un gate de UI a propósito:
no cifra ni desbloquea la clave AES real de `CryptoService`/SMTP —
evaluado y diferido para no arriesgar dejar esa configuración
inaccesible por un bug de esta primera versión.

- Bug real encontrado al primer uso real: `LockScreen` vivía como
  HERMANO del `Navigator` de la app dentro de un `Stack` suelto, sin
  ningún `Overlay` ancestro para el `TextField` del PIN — tocarlo
  tiraba "No Overlay widget found" en cadena. `AppLockOverlay` ahora
  se renderiza dentro de un `Overlay` propio con un `OverlayEntry`
  persistente (`initialEntries` de `Overlay` solo se lee una vez, así
  que hace falta `markNeedsBuild()` a mano en cada cambio de estado).
- El aviso de un ingreso 'unico' desactivado (ver abajo) se mostró
  primero como notificación del sistema operativo y se corrigió a un
  SnackBar (`mostrarInfo`) — decisión explícita: es información de la
  sesión actual, no algo que amerite una notificación real.
- SnackBars propios ilegibles (blanco sobre blanco, no usaban el
  helper `mostrarExito`/`mostrarAlerta` ya existente) y varias cadenas
  nuevas en voseo inconsistente con el resto de la app (tuteo) —
  corregidos.

**Ingresos variables (frecuencia):** `Ingresos.frecuencia = 'unico'`
(pago puntual, ej. un trabajo secundario) se sumaba TODOS los meses
para siempre en el dashboard, sin filtrar por fecha — el mismo bug
existía por separado en el total de la pestaña Ingresos de
`finanzas_screen.dart`. Nuevo `IngresosDao.watchTotalIngresosMes`:
'unico' solo cuenta en el mes de su propia fecha; recurrentes
('mensual'/'quincenal'/'semanal') cuentan siempre. Un 'unico' cuyo mes
ya pasó se desactiva automáticamente al abrir la app
(`NotificationService.revisarIngresosUnicosVencidos`, llamado desde
`main.dart`) — nunca se borra, sigue en el historial, solo deja de
sumar; el aviso agrupado sale como SnackBar (`ShellScreen`, mismo
patrón que `CryptoService.claveFueRegenerada`).

**`frecuencia` (mensual/quincenal/semanal) pasó a afectar el total,
no solo mostrarse:** el campo era decorativo tanto en `Ingresos` como
en `GastosFijos`. El `monto` guardado representa lo que se
recibe/paga POR PERÍODO; nuevo `lib/utils/frecuencia.dart`
(`factorMensual`) da el multiplicador para el equivalente mensual:
mensual ×1, quincenal ×2, semanal ×52/12 (no ×4 — un mes tiene en
promedio más de 4 semanas exactas). Aplicado en
`IngresosDao.watchTotalIngresosMes` y el nuevo
`GastosFijosDao.watchTotalMensualizado`. Las cards de quincenal/semanal
muestran "≈ $X / mes" para verificar el cálculo.

**Bug de corrupción silenciosa en migraciones de salto múltiple
(v9/v10 → v12 directo):** los bloques `TableMigration` de `from < 10`
y `from < 11` (para `deudas`/`prestamos`) no declaraban
`tipoAmortizacion` en su `newColumns`. Drift reconstruye la tabla con
el schema ACTUAL de `tables.dart` (que ya incluye esa columna), pero
sin `newColumns` genera `SELECT ..., "tipo_amortizacion" FROM deudas`
asumiendo que la columna ya existía — como no existía todavía en ese
punto de la cadena, SQLite (fuera de modo estricto) reinterpreta el
identificador entre comillas dobles no reconocido como **string
literal**, guardando el texto `'tipo_amortizacion'` en vez del default
`'saldo_original'`. Corrupción silenciosa, sin ningún crash. Solo le
pega a un usuario que salta varias versiones de golpe (v9 o v10 directo
a v12) — un upgrade paso a paso (v11→v12) nunca lo dispara.
`test/db/migration_v12_test.dart` ahora cubre ambos saltos.

**Otros ajustes menores de correctitud:**
- `InteresCalculator`: convención documentada explícitamente (meses
  completos + fracción de 30 días, no solo "interés compuesto") y 5
  tests de borde nuevos (año bisiesto, fracciones de 1 día), que
  destaparon un bug real en `saldo_insoluto` — un abono fechado
  después del corte consultado se ignoraba del cálculo pero igual se
  contaba en `totalAbonado`.
- `formatCOP`: la escala larga (billón=10¹², trillón=10¹⁸) ya era la
  correcta para Colombia/LatAm — verificado, no era el bug de escala
  de EE.UU. que se sospechaba. Se corrigió sí un detalle de gramática:
  singular "1 billón" en vez de "1 billones".

## Amortización bancaria real, fixes de presupuestos y cifrado SMTP (2026-08-30) — v1.7.0+8

schemaVersion **11 → 12**: nueva columna `tipoAmortizacion` en `Deudas` y
`Prestamos` (`'saldo_original'` por default, `'saldo_insoluto'` nuevo).

**Nuevo modo de amortización `saldo_insoluto` (interés bancario real):**
hasta ahora el interés siempre se calculaba sobre el monto original
completo desde la fecha del préstamo, sin importar los abonos — los
abonos solo se restaban al final ("saldo_original", ahora explícito y
sigue siendo el default). Se agregó `saldo_insoluto`: cada abono se
aplica primero al interés causado desde el corte anterior y el resto a
capital, y el interés siguiente se calcula sobre el capital YA
reducido — así es como amortiza un crédito bancario real. Se puede
elegir por deuda/préstamo (dropdown "Interés sobre" en los formularios,
mismo patrón que "Modalidad de cálculo"). También se agregó
`InteresCalculator.calcularCuotaFija`/`calcularCuotaFijaDesdeTasa`
(sistema de amortización francés de cuota fija, el mismo que usan los
bancos colombianos para créditos de libre inversión/vehículo/
hipotecario), con un botón "Calcular cuota sugerida" en los
formularios de deuda y préstamo.

- `lib/services/interes_calculator.dart`: nueva clase `AbonoInteres`
  (fecha + monto), `_resumenSaldoInsoluto()`, `calcularCuotaFija()`,
  `calcularCuotaFijaDesdeTasa()`. `resumenPrestamo`/`calcularDeudaTotal`
  ahora aceptan `tipoAmortizacion`/`abonos`/`fechaFin` opcionales,
  retrocompatibles con todos los call sites existentes.
- `deuda_detalle.dart`/`prestamo_detalle.dart`,
  `deudas_screen.dart`/`prestamos_screen.dart`, `dashboard_screen.dart`:
  las consultas que antes sumaban abonos con `groupBy + sum` en SQL
  pasan a un join sin agregar (agrupación en Dart), porque
  `saldo_insoluto` necesita la fecha de cada abono, no solo la suma.
- Gotcha real de migración: `TableMigration` (usado en los pasos v10 y
  v11 para `deudas`/`prestamos`) reconstruye la tabla con el schema
  ACTUAL de `tables.dart` en tiempo de compilación, así que cualquier
  upgrade que pase por esos bloques ya recibía `tipoAmortizacion`
  gratis — un `addColumn` incondicional en el bloque v12 producía
  `duplicate column name` para upgrades desde v9/v10. El `addColumn`
  ahora solo corre si `from >= 11`.
- `backup_service.dart`: se descubrió (y corrigió) que restaurar un
  backup exportado antes de esta columna —o antes de `modalidadCalculo`,
  el mismo hueco existía desde schemaVersion 8 sin haberse disparado
  nunca— crasheaba (`type 'Null' is not a subtype of type 'String'`).
  Nuevo helper `_conDefaults()` completa esas columnas con su default
  antes de deserializar.

**Mensaje de presupuestos excedidos corregido:** el aviso decía
"Superaste tu presupuesto de X **este mes**" sin importar el mes real
del gasto — el cálculo (comparado contra el mes de la fecha elegida)
siempre fue correcto, el mensaje no. Ahora dice el mes correcto
("en marzo de 2026") cuando no es el mes actual. También se extendió
el chequeo a la edición de un gasto existente (antes solo corría al
crear uno nuevo), restando el monto viejo del total antes de sumar el
nuevo si ambos caen en el mismo mes/categoría.

**Cifrado SMTP — 3 huecos corregidos:**
- `CryptoService.claveFueRegenerada` no se activaba si la migración
  desde `valtiq_key.bin` fallaba por una excepción (solo si la clave
  YA estaba en el almacén seguro y era corrupta) — ahora se activa en
  ambos casos.
- Esa bandera nunca se leía en ningún lado de la app. `ShellScreen`
  ahora muestra un aviso al usuario si la clave se regeneró en este
  arranque, con acceso directo a reconfigurar el SMTP.
- Se agregó `CryptoService.usaAlmacenSeguroOverride`
  (`@visibleForTesting`) para poder mockear la rama de Keystore/
  Keychain en `flutter test` sin depender de un dispositivo real
  (`Platform.isAndroid` refleja el host real, nunca Android en CI) —
  `crypto_service_test.dart` ahora cubre esa rama completa, incluida
  la migración y sus dos modos de fallo.

## Clave de cifrado SMTP en Keystore/Keychain en Android/iOS (2026-08-27) — v1.6.0+7

Sin cambio de schema, sin bump de versión. La clave AES de
`CryptoService` dejaba de estar realmente protegida en el escenario
que importa: alguien con acceso al almacenamiento completo de la app
(dispositivo rooteado, backup vía ADB, malware) obtenía la base
cifrada y el archivo de la clave (`valtiq_key.bin`) uno junto al
otro. En Android/iOS ahora la clave se guarda en Android
Keystore/iOS Keychain vía `flutter_secure_storage`, respaldada por
hardware (TEE/StrongBox en Android, Secure Enclave en iOS) en vez de
un archivo plano. Linux/Windows mantienen el archivo como fallback:
ninguno de los dos tiene un keystore de escritorio confiable (el
crash `KeyringLocked` de `flutter_secure_storage` en Linux ya había
descartado antes ese camino ahí).

- `lib/services/crypto_service.dart`: `init()` ramifica por
  plataforma. Android/iOS leen/escriben la clave (base64) en
  `flutter_secure_storage`; Linux/Windows siguen con
  `valtiq_key.bin` en `getApplicationSupportDirectory()`.
- Migración automática y silenciosa para instalaciones Android
  existentes: si no hay clave en el almacén seguro, se busca
  `valtiq_key.bin` en `getApplicationDocumentsDirectory()` (donde
  vivía antes de este cambio), se copia al almacén seguro y se borra
  el archivo. Si no se encuentra o falla la lectura, se genera una
  clave nueva como antes (con la misma pérdida de datos cifrados
  previos que ya manejaba el caso de clave corrupta).
- iOS no tenía instalaciones previas (el proyecto no había agregado
  la plataforma iOS todavía), así que ahí no aplica migración: la
  clave se genera directo en Keychain la primera vez.
- `android/app/build.gradle.kts`: `minSdk` sube a 23 y `compileSdk` a
  36 (antes 21 y el default de Flutter) — requeridos por
  `flutter_secure_storage`, que respalda la clave en Keystore vía
  EncryptedSharedPreferences/Tink.
- `test/services/crypto_service_test.dart` no cambió: corre en el
  host de desarrollo (no Android/iOS), así que sigue ejercitando la
  rama de archivo plano sin tocar `flutter_secure_storage` — ese
  plugin no es mockeable en `flutter test` sin un dispositivo/
  emulador real, así que la rama de almacén seguro se verifica
  manualmente en un dispositivo Android antes de dar esto por
  cerrado.

## Fechas de negocio normalizadas a medianoche UTC (huso horario) (2026-08-24) — v1.6.0+7

schemaVersion **10 → 11**: las fechas de transacción (no los
timestamps de auditoría) pasan de instante local crudo a fecha civil
normalizada, eliminando el riesgo de que un viaje o cambio de zona
horaria del dispositivo corra una transacción a otro día o voltee un
badge "Vencido". Bump de versión (1.5.0+6 → 1.6.0+7) por el mismo
motivo que el ciclo anterior: incluye un cambio de schema real.

### Fix hacia adelante: fechas de negocio como valor civil, no instante
- Nuevo `lib/utils/fecha_civil.dart`: `normalizarFechaCivil(DateTime)`
  (envuelve año/mes/día en `DateTime.utc(...)` antes de guardar) y
  `fechaCivilGuardada(DateTime)` (`.toUtc()` antes de extraer
  año/mes/día al leer). Aplicado en los 5 formularios y los 2 diálogos
  de abono/pago que capturan una fecha de negocio.
- Comparaciones "vencido" (`deudas_screen.dart`, `prestamos_screen.dart`)
  y la ventana de recordatorios en
  `notification_service.dart::revisarRecordatorios()` ahora extraen el
  día civil con `.toUtc()` antes de comparar, en vez de usar
  `DateTime.now()` local crudo contra el valor guardado.
- `lib/services/interes_calculator.dart`: `fechaInicio`/`fechaFin` se
  extraen ahora vía `.toUtc()` (`_diaCivil()`); el default de
  `fechaFin` pasa de `DateTime.now()` a `normalizarFechaCivil(DateTime.now())`.
  Sin este ajuste, leer `.year`/`.month`/`.day` directo de una fecha ya
  normalizada corría el riesgo de dar el día equivocado según el huso
  del dispositivo — se verificó corriendo el test suite completo con
  `TZ=America/Bogota` (UTC-5) y `TZ=Asia/Tokyo` (UTC+9) para confirmar
  que el resultado no depende de la zona horaria de quien lo ejecuta.
- `lib/db/daos/gastos_variables_dao.dart`: los 3 métodos que filtran
  por mes construían el rango con `DateTime(anio, mes, 1)` (local);
  como la columna `fecha` ahora es UTC-medianoche, el rango pasa a
  `DateTime.utc(anio, mes, 1)` para no dejar fuera transacciones de
  inicio de mes.
- Corregido de paso: `recordatorio_form.dart` comparaba la fecha
  guardada contra la nueva con `!=` para decidir si resetear la
  deduplicación — `DateTime.==` en Dart también compara el flag
  `isUtc` (no solo el instante), así que esa comparación habría
  disparado siempre. Se cambió a `isAtSameMomentAs()`.

### Migración v10 → v11
- `lib/db/database.dart`: 7 `TableMigration` (Deudas, Prestamos,
  PagosDeuda, PagosRecibidos, Ingresos, GastosVariables, Recordatorios)
  con `CAST(strftime('%s', date(col, 'unixepoch', 'localtime')) AS
  INTEGER)` — interpreta el epoch guardado en el huso ACTUAL del
  dispositivo (no se puede saber en qué huso se creó cada dato viejo)
  y lo reconvierte a medianoche UTC de esa misma fecha civil.
  `creadoEn`/`actualizadoEn`/`ultimaNotificacion`/`ultimoEnvioCorreo`
  no se tocan.
- Nuevo test `test/db/migration_v11_test.dart`: reconstruye el schema
  v10 completo con fechas de hora arbitraria (23:47, etc.) y verifica
  que cada una migra al día civil correcto — usando
  `isAtSameMomentAs()`, no `==`, por el mismo motivo de arriba.
  Verificado también con `TZ=Asia/Tokyo`.

## Montos enteros, fix de backups viejos y corrección de docs de notificaciones (2026-08-24) — v1.5.0+6

schemaVersion **9 → 10**: todas las columnas de dinero pasan de REAL
(`double`) a INTEGER (`int`, peso colombiano entero sin centavos). Bump
de versión (1.4.0+5 → 1.5.0+6) porque este ciclo incluye un cambio de
schema real (no solo docs/fixes de UI como el ciclo anterior).

### Montos de dinero: double → int
- `lib/db/tables.dart`: `Deudas.montoOriginal`/`cuotaMensual`,
  `Prestamos.montoPrestado`, `PagosRecibidos`/`PagosDeuda.montoAbonado`,
  `Ingresos.monto`, `GastosFijos.monto`, `GastosVariables.monto`,
  `PresupuestosCategorias.limiteMensual` pasan de `RealColumn` a
  `IntColumn`. `tasaInteres` (porcentaje, no dinero) no se toca.
- Motivo: la app ya mostraba y capturaba los montos como enteros
  (`formatCOP`/`CopInputFormatter` nunca permitían decimales); usar
  `double` para el almacenamiento y el cálculo de interés compuesto
  permitía deriva de precisión de punto flotante acumulable entre
  abonos sucesivos — el "parche" ya existente de tolerancia de $1 en
  la validación de saldo pendiente era, en parte, un síntoma de esto.
- Migración v9→v10 (`lib/db/database.dart`): 8 `TableMigration` con
  `CAST(ROUND(columna) AS INTEGER)` para redondear (no truncar) los
  valores existentes al peso más cercano.
- `lib/services/interes_calculator.dart`: entradas/salidas de dinero
  en `int`; el cálculo intermedio sigue en `double` (fórmula continua)
  y se redondea una sola vez al final antes de devolver el resultado.
- `lib/utils/format.dart`/`currency_input.dart`: `formatCOP`/
  `formatCOPInput` amplían su firma a `num` (compatibles con `int` y
  `double`, sin cambio visual); `parseCOP` devuelve `int?` en vez de
  `double?`.
- Nuevo test `test/db/migration_v10_test.dart`: reconstruye el schema
  v9 completo sobre SQLite en memoria y verifica el redondeo correcto
  de la migración.

### Fix: restaurar un backup viejo ya no falla
- `lib/services/backup_service.dart`: un backup exportado antes de
  esta migración serializa el dinero como `double` (ej. `500000.0`);
  al restaurarlo, el `fromJson` generado por drift para una columna
  `int` rechazaba ese tipo (`TypeError`). `importarDatos()` ahora pasa
  cada fila por `_enteroEnClaves()`, que redondea las claves
  monetarias conocidas antes de deserializar.
- Nuevo test `test/services/backup_service_test.dart`: cubre el
  round-trip normal y la restauración de un backup con montos
  fraccionarios simulando el formato viejo.

### Corrección de documentación: notificaciones
- `docs/ARCHITECTURE.md`, `docs/decisions/003-android-inexact-notifications.md`
  y `docs/background-notifications-android.md` describían
  `AndroidScheduleMode.inexact` como mecanismo activo de scheduling en
  Android. El código real (`lib/services/notification_service.dart`)
  nunca lo implementó: solo revisa y dispara recordatorios de forma
  inmediata al abrir/reanudar la app, sin ningún scheduling futuro.
  Los 3 documentos se corrigieron para describir el comportamiento
  real.

### Limpieza post-migración: consistencia y tolerancias que ya sobraban
- `lib/screens/finanzas/finanzas_screen.dart`: los 3 totales (gastos
  variables, ingresos, gastos fijos) usaban `fold<double>` sobre listas
  donde `.monto` ya es `int` — funcionaba por promoción automática de
  Dart, pero quedaba inconsistente con el resto del proyecto. Ahora
  `fold<int>`; `_totalRow` amplía su parámetro a `num` (mismo patrón de
  `format.dart`).
- `lib/screens/deudas/deuda_detalle.dart` y
  `lib/screens/prestamos/prestamo_detalle.dart`: la condición
  `saldoPendienteActual <= 1` (detecta el pago del 100% para
  auto-marcar como pagada) pasa a `<= 0` — el margen de 1 peso existía
  para absorber deriva de punto flotante, que ya no es posible con
  aritmética entera exacta. La tolerancia de $1 en la *validación* del
  monto máximo del abono (regla de negocio distinta, no relacionada con
  precisión) no se tocó.
- Nuevo test `test/screens/deuda_detalle_flow_test.dart`: cubre el
  flujo real de registrar un abono exacto (marca pagada en 0) y uno
  $1 por debajo (no la marca).

## Rebrand visual, dashboard rediseñado y auto-pago (2026-08-18 a 2026-08-19) — v1.4.0+5

schemaVersion **sin cambios** este ciclo (sigue en 9) — no hay tablas,
columnas ni migraciones nuevas.

### Rebrand: paleta casi-negro/hueso y 4 acentos (antes 6)
- `AppColors` (`theme/app_colors.dart`): fondo/superficie oscuros pasan de
  azulados (`#121820`/`#1E2530`) a casi-negro neutro
  `fondoOscuro = #121212` / `superficieOscuro = #1C1C1C`; fondo/superficie
  claros pasan de blanco puro a hueso cálido
  `fondoClaro = #F5F0E6` / `superficieClaro = #FAF6ED`; texto/texto
  secundario ajustados a juego (`textoClaro #211E19`,
  `textoSecundarioClaro #756F63`, `textoOscuro #F1EFE9`,
  `textoSecundarioOscuro #9A9D97`). `acento`/`positivo` por defecto pasan de
  menta (`#2DD4A0`) a esmeralda oscuro (`#1E8A63`)
- `apariencia_screen.dart`: los 6 acentos predefinidos (Menta, Índigo,
  Ámbar, Rosa, Cielo, Coral) se reemplazan por 4: **Esmeralda oscuro**
  (`#1E8A63`, default), **Dorado** (`#B08D3E`), **Vino** (`#8B3A46`),
  **Morado** (`#6B4E8C`)
- `app_theme.dart`: `CardTheme` gana un borde sutil
  (`textoSecundario.withValues(alpha: 0.12)`) en ambos temas para separar
  las cards del fondo ahora que ya no hay contraste blanco/gris; colores de
  `DividerThemeData` ajustados a la nueva paleta
- Fix: ~13 lugares usaban `AppColors.acento`/`AppColors.positivo` fijos en
  vez de `Theme.of(context).colorScheme.primary`, así que no seguían el
  acento dinámico elegido por el usuario. 12 usos de `AppColors.acento` en
  `acerca_de_screen.dart` (tinte del logo, ícono de escudo),
  `dashboard_screen.dart` (tinte del logo, ícono "Prestado activo"),
  `deudas_screen.dart`/`prestamos_screen.dart` (ícono "Reactivar"),
  `prestamo_detalle.dart` (interés acumulado y diferencia por interés),
  `recordatorios_screen.dart` (ícono "Probar notificación") y
  `form_widgets.dart` → `FormSection` (ícono + fondo del contenedor) se
  corrigieron a `theme.colorScheme.primary`. El lugar #13 era distinto: los
  4 íconos del checklist de privacidad en `_FilaPrivacidad`
  (`acerca_de_screen.dart`) usaban `AppColors.positivo` fijo — también se
  cambió al acento dinámico, ya que aquí no aplica el significado semántico
  de "éxito" que sí justifica mantener `AppColors.positivo` fijo en el
  resto de la app

### Dashboard rediseñado: cards más altas, donut animado, barras de posición
- `GridView` de resumen: `childAspectRatio` 1.6 → 1.25 (cards más altas)
- La 5ª card ("Gastos variables (mes)") pasa de compartir grid 2×3 a
  ocupar el ancho completo en su propia fila, con alto calculado a partir
  del ancho de una celda del grid (`Builder` + `MediaQuery.sizeOf`) para
  mantener las mismas proporciones que las otras 4
- Espaciado normalizado a `AppSpacing.md` en todo el Dashboard (antes había
  un salto a `AppSpacing.lg` antes de Balance Mensual)
- `_PosicionPrestamosCard` se mueve arriba de Balance Mensual y gana una
  `BarraProgreso` bajo cada monto (prestado y deudas), mostrando la
  fracción de la posición total que representa cada uno
- Nuevo donut/pie animado en `_BalanceMensualCard`:
  `_BalanceDonut`/`_BalanceDonutPainter` (`dashboard_screen.dart`)
  reemplazan la lista simple de `_FilaMonto` por un anillo proporcional
  (gastos fijos / gastos variables / disponible), animado con
  `TweenAnimationBuilder` (600ms, `Curves.easeOutCubic`); si gastos +
  variables superan los ingresos, se reescalan entre sí para llenar el
  anillo sin la porción "disponible" (evita solapar arcos más allá de
  360°). Iteraciones dentro del mismo ciclo:
  - diámetro fijo (100) → parametrizado (`diametro`), con layout
    responsivo vía `LayoutBuilder`: apilado (donut 160 centrado arriba,
    montos abajo) en pantallas < 360px de ancho; lado a lado (donut 130)
    en pantallas más anchas
  - fix de costura visual entre segmentos: `dibujarArco` extiende el
    `sweepAngle` en 0.025 radianes de solape y fija `isAntiAlias = true`
    en todos los `Paint`, para que los colores se toquen de más en vez de
    dejar una línea/gap
  - el monto "Disponible" se mide con `TextPainter` antes de dibujar: si
    cabe legible dentro del anillo (`cabeAdentro`, ancho ≤ 78% del
    diámetro interior a tamaño 10) se muestra centrado con
    `FittedBox(scaleDown)` como antes; si no cabe, el anillo — que sigue
    dibujándose siempre con las fracciones reales, nunca vacío ni parcial
    — pasa a rellenarse como una torta sólida (`relleno: true` en
    `_BalanceDonutPainter`: radio completo, `PaintingStyle.fill`,
    `useCenter: true` en `drawArc`, mismos colores proporcionales) y el
    monto se muestra debajo en su propia línea

### Bug de formateo de montos: overflow de Int64 en formatCOP/formatCOPInput
- Causa raíz: `monto.abs().round()` sobre un `double` gigantesco se
  satura silenciosamente en `Int64.max` (`9223372036854775807`) en vez de
  lanzar error, mostrando un número mucho más chico e incorrecto en vez
  del monto real
- Fix: conversión basada en `String` (`abs.toStringAsFixed(0)`) que nunca
  pasa por `int`, en `formatCOP` (`utils/format.dart`) y `formatCOPInput`
  (`utils/currency_input.dart`)
- Notación compacta agregada en `formatCOP` para magnitudes extremas:
  `abs >= 1e12` → "X,XX billones" (÷1e12), `abs >= 1e18` → "X,XX
  trillones" (÷1e18), coma decimal (es_CO); así un monto nunca produce una
  cadena de 15+ dígitos que rompa layouts
- Endurecido contra un segundo borde: `toStringAsFixed` de Dart cae a
  notación exponencial (`"1e+21"`) en magnitudes ≥ 1e21, y el coeficiente
  ya dividido por 1e12/1e18 puede seguir alcanzando ese umbral si el monto
  original es lo bastante extremo. `numero_utils.dart` define
  `maxCoeficiente = 999999999999999.0`, usado por `format.dart`'s
  `_formatEscala` para acotar el coeficiente antes de formatear (agrega
  un `+` cuando el clamp se activa, y recorta un `,00` final si aplica)
- `formatCOPInput` necesitaba la misma protección pero debe preservar los
  dígitos exactos (es el formateador de edición en vivo, sin notación
  compacta), así que usa su propio clamp local en `currency_input.dart`:
  `_maxValorEdicion = 999999999999999868928.0` — no un literal de 21
  nueves, que como `double` se redondea exactamente a `1e21` (el propio
  umbral a evitar) y seguiría cayendo en notación exponencial; este es el
  `double` representable más grande estrictamente menor a `1e21`

### BarraCategoria: layout en dos líneas
- `BarraCategoria` (`utils/form_widgets.dart`), usado en Finanzas →
  Gastos Variables y en el Dashboard → Presupuestos, pasa de una sola
  `Row` (ícono + categoría + barra + monto) a dos líneas: fila superior
  con ícono + categoría + monto (alineado a la derecha), `_PistaBarra` en
  su propia fila de ancho completo debajo — la barra ya no se comprime
  casi a cero cuando el monto es largo. Padding vertical exterior
  `AppSpacing.xs` → `AppSpacing.sm`, con un nuevo espacio `AppSpacing.xs`
  entre ambas filas
- El monto se envuelve además en `Flexible` +
  `FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight)`
  para que strings compactos largos (ej. "X,XX trillones") se encojan en
  vez de desbordar, sin truncar ni abreviar el texto

### Nuevo: marcar deuda/préstamo como pagado automáticamente al saldar
- `_registrarAbono` (`deuda_detalle.dart`) y `_registrarPago`
  (`prestamo_detalle.dart`): tras guardar un abono/pago exitosamente,
  recalculan el saldo pendiente real con el total actualizado
  (`pagosDeudaDao.getTotalAbonado` / `prestamosDao.getTotalAbonado` +
  `InteresCalculator.resumenPrestamo`); si el saldo resultante es ≤ 1
  (tolerancia de redondeo), llaman automáticamente a
  `DeudasDao.marcarComoPagada` / `PrestamosDao.marcarComoPagado`,
  muestran `mostrarExito` con el nombre del acreedor/deudor y vuelven a
  la lista (`Navigator.pop`)
- Siempre resuelto por `id` (`widget.deudaId` / `widget.prestamoId`) —
  nunca busca por `acreedorNombre`/`deudorNombre`, porque puede haber
  varios registros con el mismo nombre
- Mensaje de préstamo simplificado para calzar con el de deuda:
  `'Préstamo "${nombre}" ha sido pagado por completo y se movió a
  pagados.'`

### Splash nativo (Android)
- `flutter_native_splash: ^2.4.7` agregado como dev dependency (2.4.8
  existe pero requiere `meta: ^1.18.0`, incompatible con el `meta: 1.16.0`
  que el SDK de Flutter pinea vía `flutter_test`)
- `color`/`android_12.color` fijos en `"#121212"` — igual en modo claro y
  oscuro del SO, ya que el `SplashScreen` widget propio siempre usa
  `AppColors.fondoOscuro` sin importar el tema
- La imagen pasó por 3 iteraciones antes de quedar bien: el logo completo
  sin recortar (se veía distorsionado/mal encuadrado) → una imagen en
  blanco transparente (`assets/splash_blank.png`, ocultaba el ícono por
  completo) → versión final `assets/splash_icon.png`: canvas RGBA
  1152×1152 totalmente transparente con `logo_icono.png` redimensionado a
  672×672 (`LANCZOS`) y pegado centrado
- Tras cambiar la config hay que correr `dart run
  flutter_native_splash:create` para regenerar los recursos nativos de
  Android (`android/app/src/main/res/drawable*`, `values*/styles.xml`)

### Click derecho para eliminar abonos/pagos en escritorio
- `onSecondaryTap` agregado junto a `onLongPress` en los ítems de lista
  de abonos (`deuda_detalle.dart`) y pagos (`prestamo_detalle.dart`),
  ambos disparando `onEliminar` — antes solo se podía eliminar con
  long-press, poco natural con mouse en Linux/Windows

## Ciclo de estabilización post-Fase 7, continuación (2026-07 a 2026-08) — v1.3.0+4

### Presupuestos por categoría — límites mensuales de gasto
Funcionalidad nueva completa: tabla, pantalla de configuración,
progreso en el Dashboard y aviso al superar el límite.
- schemaVersion 8 → 9: nueva tabla `PresupuestosCategorias` (id,
  categoria, limiteMensual, creadoEn, actualizadoEn) con restricción
  `UNIQUE` en `categoria` (una sola fila de límite por categoría);
  migración `if (from < 9)` crea la tabla en bases existentes
- De paso se resuelven los dos `TODO` pendientes desde el ciclo
  anterior: `@TableIndex` en `PagosRecibidos.prestamoId` y
  `PagosDeuda.deudaId`; la migración también los crea vía
  `CREATE INDEX IF NOT EXISTS` para instalaciones que ya existían (las
  nuevas los reciben gratis por `onCreate`)
- Nuevo `PresupuestosCategoriasDao`: `watchPresupuestos`,
  `getAllPresupuestos` (para el backup), `getPresupuestoPorCategoria`,
  `upsertPresupuesto`, `eliminarPresupuesto`
- Nueva pantalla `PresupuestosScreen` (Ajustes → "Presupuestos por
  categoría"): lista las 8 categorías de `CategoriaGasto` con su
  límite actual o "Sin límite"; tocar una abre un diálogo para
  definir/editar el monto o quitar el límite existente
- Fix: el diálogo de edición creaba y destruía a mano un
  `TextEditingController` justo después de `Navigator.pop`, pero el
  `TextFormField` seguía vivo durante la animación de cierre del
  diálogo — reconstruirlo con el controller ya destruido lanzaba
  `A TextEditingController was used after being disposed`. Solucionado
  extrayendo el contenido del diálogo a su propio `StatefulWidget`
  (`_EditarPresupuestoDialog`), que crea y destruye su controller en su
  propio ciclo de vida (`initState`/`dispose`) en vez de manejarlo a
  mano desde la pantalla contenedora
- Fix: `upsertPresupuesto` usaba `insertOnConflictUpdate`, que por
  defecto resuelve conflictos contra la primary key (`id`) — como la
  pantalla nunca envía el `id` (no lo conoce de antemano si es la
  primera vez), SQLite intentaba insertar una fila nueva en vez de
  actualizar, chocando con la restricción `UNIQUE` de `categoria` y
  lanzando `UNIQUE constraint failed`. Ahora el conflicto apunta
  explícitamente a `categoria`
  (`onConflict: DoUpdate(..., target: [presupuestosCategorias.categoria])`)
- Nueva card `_PresupuestosCard` en el Dashboard (después del
  comparativo por categorías): por cada categoría con límite definido,
  reutiliza `BarraCategoria` (que ahora acepta un `colorOverride`
  opcional) para mostrar el gasto del mes vs. el límite, ordenadas de
  mayor a menor porcentaje usado; si no hay ningún límite definido, la
  card no se muestra. Si el gasto supera el límite, la barra se pinta
  en `AppColors.alerta` y aparece un ícono de advertencia + texto
  "Superado"
- Al registrar (no editar) un gasto variable que deja su categoría por
  encima del límite mensual, se muestra un aviso; el cálculo
  predictivo suma el monto nuevo al total ya gastado ese mes en la
  categoría antes de guardar
- Fix: ese aviso se disparaba también al editar un gasto ya existente
  cuya categoría estaba sobre el límite por otros gastos, sin relación
  con el campo que se estaba editando. Ahora el cálculo solo corre
  para gastos nuevos (`widget.gasto == null`)
- `BackupService` actualizado para incluir `presupuestosCategorias` en
  la exportación e importación (agregado en un fix aparte, apenas
  después de crear la tabla)

### Exportación e importación de datos (copia de seguridad en JSON)
- Nuevo `BackupService` (`services/backup_service.dart`):
  `exportarDatos()` arma un JSON con versión de formato, schemaVersion,
  fecha y versión de la app, más todas las tablas de datos del usuario
  (deudas, pagosDeuda, prestamos, pagosRecibidos, ingresos, gastosFijos,
  gastosVariables, recordatorios, presupuestosCategorias);
  `importarDatos()` borra y reinserta todo dentro de una sola
  `transaction()`, respetando el orden de FK (hijos antes que padres al
  borrar, padres antes que hijos al reinsertar) y preservando los ids
  originales del archivo
- `ConfigSmtps` se excluye a propósito del backup — nunca debe salir
  del dispositivo (evita filtrar la contraseña SMTP encriptada o el
  servidor de correo en un archivo compartido)
- Nuevos métodos `getAllX()` sin filtro (para exportar todo) agregados
  a los DAOs que solo tenían streams/queries filtradas:
  `GastosFijosDao`, `GastosVariablesDao`, `PagosDeudaDao`,
  `PrestamosDao.getAllPagosRecibidos`, `RecordatoriosDao`
- Nueva pantalla `RespaldoScreen` (Ajustes → "Copia de seguridad"),
  usando `file_selector` para elegir dónde guardar o desde dónde leer
  el archivo `.json` (multiplataforma: Linux, Windows, Android);
  diálogo de confirmación antes de importar (reemplaza TODOS los datos
  actuales, acción irreversible)
- Backups viejos o parciales no fallan si les falta alguna clave: se
  tratan como lista vacía en vez de lanzar excepción
- Validación mínima del archivo antes de tocar la base de datos: si
  `datos` no es un `Map`, lanza `FormatException` con mensaje claro en
  vez de un error críptico de parseo

### Sistema unificado de notificaciones (SnackBar)
- Nuevo `utils/notificaciones.dart`: `mostrarExito`, `mostrarAlerta`,
  `mostrarInfo`, cada una con su ícono (`check_circle_outline`,
  `error_outline`, `info_outline`) y color (`AppColors.positivo`,
  `AppColors.alerta`, el acento dinámico del usuario vía
  `Theme.of(context).colorScheme.primary`) consistentes
- `SnackBarThemeData` agregado al tema claro y oscuro:
  `SnackBarBehavior.floating`, esquinas redondeadas
  (`AppSpacing.radiusMd`), texto blanco
- Reemplazadas las 28 llamadas sueltas a
  `ScaffoldMessenger.of(context).showSnackBar(...)` repartidas en 15
  archivos (formularios de deuda/préstamo/ingreso/gasto, pantallas de
  deudas/préstamos/finanzas/recordatorios/config SMTP/respaldo) por la
  función que corresponde según el tipo de mensaje, sin cambiar el
  texto de ningún mensaje existente

### Barra de progreso de pago en Deudas y Préstamos
- Nuevo widget `BarraProgreso` en `form_widgets.dart`: envoltorio de
  `_PistaBarra` (ya usado por `BarraCategoria`/`BarraCategoriaComparada`)
  que recibe una `fraccion` ya calculada por quien llama y la satura a
  [0, 1] si no es finita
- Cada tarjeta de Deudas y Préstamos (`_DeudaCard`/`_PrestamoCard`)
  muestra ahora, debajo del saldo, una barra de progreso + porcentaje:
  "% pagado" en Deudas, "% cobrado" en Préstamos, calculado como
  `abonado / (abonado + saldoConInteres)`

### Fix: las pestañas del Shell se construyen recién al visitarlas
- `ShellScreen` mantenía las 5 pantallas dentro de un único
  `IndexedStack`, que las construye a todas de entrada aunque solo una
  sea visible — cualquier animación de entrada (el fundido de
  `AnimatedSwitcher`, el crecimiento de las barras con
  `TweenAnimationBuilder`) ya había terminado de correr antes de que el
  usuario llegara a ver esa pestaña por primera vez
- Ahora cada pantalla se reemplaza por un `SizedBox.shrink()` hasta que
  se visita por primera vez (lista `_visitada` por índice, actualizada
  en `_cambiarIndice`); a partir de ahí queda montada permanentemente,
  igual que antes (el `IndexedStack` sigue evitando reconstruir al
  volver a una pestaña ya visitada)

### Finanzas variables y Dashboard — navegación mensual y comparativos por categoría
- `CategoriaGasto` gana un color fijo por categoría (campo `color` +
  helper `colorPara`), independiente del acento personalizable y de
  `AppColors.alerta`, para que ninguna categoría se confunda
  visualmente con una alerta o con el acento activo
- Nuevos widgets reutilizables en `form_widgets.dart`: `SelectorMes`
  (navegación `< Mes Año >`, con la flecha de avanzar deshabilitada
  al llegar al mes actual) y `BarraCategoria` (barra horizontal
  proporcional coloreada por categoría)
- Finanzas → pestaña Variables: ahora navega meses históricos con
  `SelectorMes` (antes quedaba fija al mes actual) y muestra las
  barras de gasto por categoría del mes visible
- Dashboard: la card de comparación mensual (`_ComparativoCategorias`)
  pasa de mostrar solo mes actual vs. mes anterior a `StatefulWidget`
  con dos `SelectorMes` compactos independientes, permitiendo comparar
  cualquier par de meses
- Nuevo widget `BarraCategoriaComparada`: dos mini-barras apiladas por
  categoría más una insignia de variación (`_InsigniaVariacion`)
- `_PistaBarra` factorizado como widget privado compartido entre
  `BarraCategoria` y `BarraCategoriaComparada` para no duplicar el
  track de la barra
- `SelectorMes` gana `mesExcluido` opcional: deshabilita la flecha
  (anterior o siguiente) que llevaría exactamente a ese mes. Los dos
  `SelectorMes` del comparativo del Dashboard se pasan `mesExcluido`
  cruzado (`_mesA` excluye `_mesB` y viceversa) para que nunca puedan
  terminar mostrando el mismo mes; Finanzas Variables no lo usa
- `_InsigniaVariacion`: por encima de +300% de aumento, en vez de
  seguir mostrando un porcentaje (que llegaba a ser ilegible, ej.
  $1.000 → $500.000 = 49900%), muestra un multiplicador
  (`↑ ×20`); bajadas y alzas ≤300% siguen mostrando el porcentaje
  normal
- Estados vacíos con ícono: tanto el mensaje de la card comparativa
  del Dashboard ("Sin gastos en {mes}", vía nuevo método
  `_estadoVacio`) como el de Finanzas Variables ("No hay gastos
  variables este mes") anteponen un `Icon(Icons.calendar_month_outlined)`
  para que se note de un vistazo que es un estado intencional y no un
  error o pantalla en blanco
- Animaciones (solo Flutter puro, sin dependencias nuevas):
  `_PistaBarra` anima `widthFactor` de 0 al valor final con
  `TweenAnimationBuilder` (600ms, `Curves.easeOutCubic`), heredada por
  `BarraCategoria` y `BarraCategoriaComparada`; el bloque que depende
  del mes visible (total + barras + lista en Finanzas Variables;
  resumen + barras pareadas en el comparativo del Dashboard) hace un
  fundido con `AnimatedSwitcher` (400ms) al cambiar de mes
- Fix: `SelectorMes` desbordaba (overflow) en celulares cuando el
  comparativo del Dashboard mostraba dos selectores lado a lado con
  el nombre completo del mes (ej. "Julio 2026"). Ahora es responsivo:
  en pantallas angostas (`MediaQuery.sizeOf(context).width < 600`)
  abrevia a formato "Jul 26"; en pantallas anchas (tablet/desktop)
  mantiene el nombre completo
- Fix: `_InsigniaVariacion` podía mostrar "↓ 100%" en una baja que en
  realidad dejaba remanente (ej. $5.000 → $5 = -99.9%, que `.round()`
  inflaba a -100%). Ahora una baja solo se muestra como "100%" cuando
  la categoría se elimina por completo (`montoB == 0`); si queda
  remanente se topa en 99%

### Integridad de datos y ciclo de vida de recordatorios
- Borrado de deudas/préstamos con pagos asociados ahora es
  transaccional y respeta integridad referencial (FK enforcement);
  manejo de errores agregado a los formularios de recordatorio y SMTP
- Ciclo de vida de recordatorios ligados a deuda/préstamo/gasto fijo
  centralizado en los DAOs (antes vivía repetido e incompleto en las
  pantallas): marcar pagado/activo, eliminar y reactivar el registro
  original ahora sincronizan correctamente la activación del
  recordatorio vinculado, sin importar desde qué pantalla se dispare
- Nuevo botón "vaciar inactivos" en Recordatorios (borrado masivo
  manual de recordatorios desactivados)
- Eliminado `marcarComoVencido` de PrestamosDao (código muerto, sin
  caller y desincronizado del ciclo de vida de recordatorios)

### Seguridad
- CryptoService migrado de AES-256-CBC a AES-GCM autenticado; ante
  fallo de desencriptado (clave o formato antiguo) se autoregenera la
  clave y se loguea, en vez de crashear
- En Linux/Windows, la base de datos (valtiq.db) y la clave de
  encriptación (valtiq_key.bin) se mueven de la carpeta de Documentos
  del usuario a la carpeta de soporte de la app
  (getApplicationSupportDirectory); Android no cambia (sigue en su
  directorio de documentos privado, ya usado por instalaciones
  existentes)
- Android: `allowBackup="false"` en AndroidManifest.xml — sin esto,
  Auto Backup/`adb backup` podían extraer `valtiq.db` +
  `valtiq_key.bin` juntos y desencriptar la contraseña SMTP

### Validaciones UX
- Abonos y pagos a deudas/préstamos ya no pueden superar el saldo
  pendiente real (sin recortar a 0), cerrando un loophole que
  permitía sobrepagar de a $1 indefinidamente una vez saldada la
  deuda

### Rendimiento
- revisarRecordatorios() carga en batch las referencias de
  deuda/préstamo/gasto de todos los recordatorios en vez de una query
  por recordatorio, y reutiliza una sola conexión SMTP para todos los
  correos de una misma revisión
- Quitada la animación de fade al cambiar de pestaña en el Shell de
  navegación (reconstruía las 5 pantallas en cada cambio)

### Refactors — reducción de duplicación
- `FormularioGuardadoMixin` aplicado a los 6 formularios principales
  y a los diálogos de registrar abono/pago
- `theme.colorSecundario` (AppThemeExtension) reemplaza el cálculo
  repetido de isDark en 7 pantallas
- `InfoRow` compartido entre las pantallas de detalle de deuda y
  préstamo
- `CategoriaGasto` como origen único de nombre+ícono de categoría de
  gasto variable
- `AppChip` y `AtenuableCard` reemplazan chips y el patrón
  Opacity(0.6) duplicados en varias pantallas
- Tests agregados para SmtpService, DeudasDao, PrestamosDao,
  formatCOP y helpers de formato de fecha

### Preparación para publicación
- Firma de release Android configurada con keystore

## Ciclo de estabilización post-Fase 7 (2026-06) — v1.2.0

### Correcciones críticas (Tanda A)
- getSingle() → getSingleOrNull() en todos los DAOs de detalle
  (Deudas, Prestamos, GastosFijos, Ingresos, Recordatorios);
  getSaldoPendiente() en PrestamosDao actualizado con null-guard
- Recordatorios con referencia a deuda/préstamo/gasto eliminado
  ya no crashean: null-guard en notification_service.dart por cada
  case del switch de referenciaTabla
- parseCOP() force-unwrap eliminado en 7 formularios y diálogos;
  reemplazado por guard con SnackBar de error
- try-catch añadido en todos los métodos _guardar() de formularios
  y diálogos de abono/pago (7 archivos)
- snapshot.hasError añadido en los 18 StreamBuilder de la app

### Validaciones UX y lógica de negocio (Tanda B)
- Tasa de interés negativa rechazada en validadores de deuda_form
  y prestamo_form
- Cuota mensual no puede superar el monto original (validador en
  deuda_form)
- Fecha de alerta de recordatorio no puede ser en el pasado
  (firstDate: DateTime.now() en recordatorio_form)
- Marcar deuda/préstamo como pagado desactiva automáticamente sus
  recordatorios vinculados (nuevo método
  desactivarRecordatoriosPorReferencia en RecordatoriosDao)
- _referenciaId se limpia al cambiar tipo de referencia a 'ninguna'
  en recordatorio_form

### Seguridad (Tanda C)
- Contraseña SMTP ya no se precarga descifrada al abrir la pantalla;
  campo inicia vacío con hint text; al guardar con campo vacío
  conserva la contraseña cifrada existente
- _escapeHtml() completada con &quot; y &#x27; (antes solo escapaba
  &, < y >)

### Optimizaciones internas (Tanda D)
- 3 streams en finanzas_screen.dart convertidos de métodos a campos
  late final inicializados en initState
- _BalanceMensualCard simplificada de 3 StreamBuilder anidados a 1,
  usando StreamController.broadcast() con 3 StreamSubscription en
  _DashboardScreenState
- TODO comments añadidos en tables.dart para índices en
  PagosRecibidos.prestamoId y PagosDeuda.deudaId (schemaVersion 9)

### Tests unitarios (Tanda E — 60 tests en total)
- test/services/interes_calculator_test.dart: 13 tests de interés
  simple, compuesto, edge cases y convención bancaria días 29-31
- test/services/crypto_service_test.dart: 9 tests de roundtrip,
  IV aleatorio, manejo de errores
- test/utils/currency_input_test.dart: 17 tests de parseCOP,
  formatCOPInput y roundtrip
- test/db/gastos_variables_dao_test.dart: 10 tests de insert,
  filtro por mes, totalMes con BD vacía (fix del bug crítico),
  y delete

### Lógica bancaria y schemaVersion 8
- InteresCalculator: convención bancaria colombiana para días 29-31;
  función _aniversario() que usa el último día del mes cuando el día
  de inicio no existe en el mes destino
- Deudas propias: nueva opción de interés compuesto (campo
  modalidadCalculo añadido a la tabla Deudas con default 'simple');
  migración schemaVersion 7 → 8
- deuda_detalle.dart: cálculo de saldo usa resumenPrestamo() en lugar
  de calcularInteresSimple(), respetando modalidadCalculo de cada deuda
- Fecha de abono/pago no puede ser en el futuro (lastDate: DateTime.now()
  en diálogos de deuda_detalle y prestamo_detalle)
- Bump de versión: 1.1.0+2 → 1.2.0+3

## Fase 7 — Gastos variables e inteligencia financiera (2026-06)

- Nueva tabla GastosVariables (schemaVersion 6 → 7): id, descripcion,
  monto, categoria, fecha, notas (nullable), creadoEn
- GastosVariablesDao: watchGastosVariables, watchGastosPorMes,
  watchTotalPorCategoria, watchTotalMes, insert/update/delete
- Fix bug: watchTotalMes usaba watchSingle() que lanzaba excepción
  cuando no había filas; reemplazado por watch() con fallback a 0.0
- Nueva sección "Variables" en Finanzas con SegmentedButton de tres
  pestañas (Ingresos, Gastos Fijos, Variables); formulario de alta
  y edición con campo descripcion, monto, categoria (8 opciones) y fecha
- Dashboard ampliado: quinta card "Gastos variables (mes)"
- Balance mensual ahora descuenta también gastos variables al disponible
- Nueva card "Comparación con el mes pasado": frase resumen en lenguaje
  natural del total, desglose por categoría de diferencias > 0;
  muestra mensaje vacío si no hay datos del mes actual o del anterior
- Versión dinámica en Acerca de: FutureBuilder con PackageInfo.fromPlatform()
  muestra la version del APK en lugar de texto estático
- package_info_plus añadido a dependencias
- Bump de versión: 1.0.0+1 → 1.1.0+2

## Fase 6 — Saldos reales, personalización y limpieza (2026-06)

- Dashboard: saldo de deudas y préstamos calculado con
  capital + interés acumulado − abonos (antes mostraba
  montoOriginal sin descontar abonos)
- Lista de deudas: nueva fila "Saldo pendiente" en cada
  tarjeta, igual al patrón ya existente en lista de préstamos
- Pantalla "Acerca de" en Ajustes: versión, licencia GPL v3,
  enlace al repositorio y sección de privacidad
- Color de acento personalizable: 6 opciones predefinidas,
  persistido en SharedPreferences, propagado via acentoNotifier
- Botón Guardar, barra de navegación inferior y SegmentedButton
  responden al color de acento activo en ambos temas
- pubspec.yaml: description actualizada
- Validación de formato email en configuración SMTP
- Eliminados métodos muertos en DAOs: getAllRecordatorios,
  getRecordatoriosProximos, getTotalDeudaActiva,
  getAllGastosFijos, getTotalGastosFijosActivos
- Documentación completa: README, ARCHITECTURE, CHANGELOG,
  ADRs y docs de notificaciones

## Fase 5 — Notificaciones Android y recordatorios (2026-06)

- NotificationService ampliado para Android: canal
  valtiq_recordatorios, icono @drawable/ic_stat_notif,
  solicitud de permiso POST_NOTIFICATIONS en Android 13+
- revisarRecordatorios() con deduplicación por frecuencia
  (unica/diaria) y canal (sistema/correo) usando
  ultimaNotificacion y ultimoEnvioCorreo
- Lógica de repetir mensual: avanza fechaAlerta al mes
  siguiente tras disparar
- Notificaciones futuras programadas en Android con
  AndroidScheduleMode.inexact (~15 min tolerancia,
  sin permisos especiales)
- schemaVersion 5 → 6: agregar horaAviso, minutoAviso
  a Recordatorios
- WorkManager evaluado y descartado (falla silenciosamente
  en Samsung con battery optimization activa)
- Fix overflow en tarjeta de préstamos (Row → Wrap)
- Fix selector de hora: MediaQuery fuerza formato 12h AM/PM

## Fase 4 — Soporte Android (2026-05-30)

- NotificationService: rama Android con
  AndroidInitializationSettings y AndroidNotificationDetails
- AndroidManifest.xml: permisos INTERNET y POST_NOTIFICATIONS
- Diálogos de abono/pago: ancho fijo → double.maxFinite
  para evitar overflow en móvil
- Íconos de lanzamiento generados para todas las densidades
  mipmap (mdpi a xxxhdpi)
- docs/ANDROID.md: guía de compilación y diferencias vs desktop

## Fase 3 — Soporte Windows (2026-05-27)

- NotificationService: WindowsInitializationSettings y
  WindowsNotificationDetails; cancel() en try-catch
- crypto_service.dart: path.join() para compatibilidad Windows
- windows/runner/main.cpp: título capitalizado
- windows/runner/Runner.rc: metadatos capitalizados
- windows/runner/win32_window.cpp: tamaño mínimo 800×600
- docs/WINDOWS.md: guía de compilación y limitaciones

## Fase 2 — Recordatorios y SMTP (2026-05)

- Nueva tabla Recordatorios (schemaVersion 2 → 4)
- RecordatoriosDao con streams reactivos
- Pantalla de recordatorios: lista, formulario, detalle
- Notificaciones por sistema operativo y correo SMTP
- SMTP: template HTML, encriptación AES-256 (CryptoService,
  clave en valtiq_key.bin)
- PagosDeuda: nueva tabla para abonos a deudas propias
- Mejoras visuales en formularios: spacing, iconos,
  chips de fecha, FormSaveButton
- Fix: eliminación de deudas pagadas
- Locale es_CO: calendario en español, formato COP

## Fase 1 — Core (2026-05)

- Tablas drift: Deudas, Prestamos, PagosRecibidos,
  Ingresos, GastosFijos (schemaVersion 1)
- 5 DAOs con queries reactivas
- 7 pantallas: Dashboard, Deudas, Préstamos, Finanzas,
  Recordatorios, Ajustes (Apariencia + Config SMTP)
- InteresCalculator: interés simple y compuesto por
  meses calendario con prorrateo de días parciales
- Tema claro/oscuro con themeModeNotifier (ValueNotifier)
  persistido en SharedPreferences
- Formateo COP colombiano (CopInputFormatter, formatCOP)
- Shell de navegación con BottomNavigationBar de 5 pestañas
- SplashScreen con inicialización de BD y servicios

## Fase 0 — Setup inicial (2026-05-22)

- Setup inicial del proyecto Flutter
