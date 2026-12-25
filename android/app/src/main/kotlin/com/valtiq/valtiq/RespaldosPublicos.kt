package com.valtiq.valtiq

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteConstraintException
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.provider.Settings
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.widget.Toast
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Archivos de respaldo en Documents/Valtiq, la carpeta pública del
 * dispositivo. Está fuera de los datos de la app: sobrevive a "Borrar datos"
 * y a desinstalar.
 *
 * - Android 10+: MediaStore, sin permisos. Solo se ven los archivos que creó
 *   esta instalación. Para leer los de antes (tras "Borrar datos" o
 *   reinstalar), el usuario da acceso a la carpeta una vez; desde ahí todo
 *   se hace por ese acceso, que también ve y poda las copias viejas.
 * - Android 6 a 9: archivo directo, con el permiso de almacenamiento. Aquí
 *   nunca se pide solo: la app explica antes para qué es.
 */
class RespaldosPublicos(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val carpetaRelativa = Environment.DIRECTORY_DOCUMENTS + "/Valtiq/"
    private val prefs = activity.getSharedPreferences("valtiq_respaldos", Context.MODE_PRIVATE)
    private val resolver = activity.contentResolver

    private val principal = Handler(Looper.getMainLooper())
    // Respuesta que espera una pantalla del sistema, con su código de
    // petición.
    private var pendiente: Pair<Int, MethodChannel.Result>? = null
    private val porExportar = porExportar(activity)

    fun registrar(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "valtiq/respaldos")
            .setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "guardar" -> enSegundoPlano(result) {
                guardar(call.argument<String>("nombre")!!, call.argument<ByteArray>("datos")!!)
            }
            "listar" -> enSegundoPlano(result) { listar() }
            "leer" -> enSegundoPlano(result) { leer(call.argument<String>("nombre")!!) }
            "borrar" -> enSegundoPlano(result) { borrar(call.argument<String>("nombre")!!) }
            "puedeHaberCopias" -> enSegundoPlano(result) { puedeHaberCopias() }
            "necesitaCarpeta" -> enSegundoPlano(result) {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && arbol() == null
            }
            "pedirCarpeta" -> pedirCarpeta(result)
            "elegirCopia" -> elegirCopia(result)
            "exportar" -> exportar(
                call.argument<String>("nombre")!!,
                call.argument<ByteArray>("datos")!!,
                result,
            )
            "permiso" -> result.success(estadoPermiso())
            "pedirPermiso" -> pedirPermiso(result)
            "abrirAjustes" -> {
                activity.startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null),
                    ),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun enSegundoPlano(result: MethodChannel.Result, tarea: () -> Any?) {
        trabajo.execute {
            try {
                val valor = tarea()
                principal.post { result.success(if (valor == Unit) null else valor) }
            } catch (e: Exception) {
                principal.post { result.error("respaldos", e.message, null) }
            }
        }
    }

    /** Devuelve false si falta el permiso de almacenamiento (Android 6 a 9). */
    private fun guardar(nombre: String, datos: ByteArray): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val arbol = arbol()
            // Con acceso a la carpeta se ven también las copias de otra
            // instalación: de esas no sobra ninguna.
            val ultima = prefs.getString(K_ULTIMA, null)
            val anteriores = archivos(arbol)
                .filterKeys { esDelDia(it, nombre) && (arbol == null || it == ultima) }
            // Va en un archivo nuevo: la copia anterior del día se borra solo
            // cuando la nueva ya está completa en el disco.
            val uri = if (arbol != null) crearEnArbol(arbol, nombre) else crear(nombre)
            try {
                escribir(resolver.openOutputStream(uri, "wt")!!, datos.inputStream())
            } catch (e: Exception) {
                runCatching { quitar(uri) }
                throw e
            }
            // MediaStore puede reusar el registro de un archivo que ya no está:
            // la nueva saldría también entre las anteriores.
            val nueva = nombreDe(uri) ?: return true
            prefs.edit().putString(K_ULTIMA, nueva).apply()
            for ((n, anterior) in anteriores) if (n != nueva) runCatching { quitar(anterior) }
            return true
        }
        if (!tienePermisoLegado()) return false
        val carpeta = carpetaLegada()
        carpeta.mkdirs()
        // Se escribe aparte y se renombra: un corte a mitad no deja el
        // respaldo del día a medias.
        val temporal = File(carpeta, "$nombre.tmp")
        try {
            escribir(FileOutputStream(temporal), datos.inputStream())
            check(temporal.renameTo(File(carpeta, nombre))) { "no se pudo renombrar $nombre" }
        } finally {
            temporal.delete()
        }
        return true
    }

    /**
     * Escribe y espera a que quede en el disco. Sin espacio, Android puede
     * aceptar los datos y perderlos después: solo `sync` lo descubre.
     */
    private fun escribir(salida: OutputStream, datos: InputStream) = salida.use {
        datos.copyTo(it)
        try {
            Os.fsync((it as FileOutputStream).fd)
        } catch (e: ErrnoException) {
            // Un proveedor en la nube recibe los datos por una tubería, que no
            // tiene disco que esperar.
            if (e.errno != OsConstants.EINVAL) throw e
        }
    }

    /**
     * Si [otro] es una copia del mismo día que [nombre]: se llama igual o con
     * el " (1)" que agrega Android cuando el nombre ya existe.
     */
    private fun esDelDia(otro: String, nombre: String): Boolean =
        Regex(Regex.escape(nombre.removeSuffix(".json")) + """( \(\d+\))?\.json""").matches(otro)

    private fun listar(): List<String> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) return archivos(arbol()).keys.toList()
        if (!tienePermisoLegado()) return emptyList()
        return carpetaLegada().list()?.toList() ?: emptyList()
    }

    private fun leer(nombre: String): ByteArray? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val uri = archivos(arbol())[nombre] ?: return null
            return resolver.openInputStream(uri)?.use { it.readBytes() }
        }
        if (!tienePermisoLegado()) return null
        val archivo = File(carpetaLegada(), nombre)
        return if (archivo.exists()) archivo.readBytes() else null
    }

    private fun borrar(nombre: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            archivos(arbol())[nombre]?.let(::quitar)
            return
        }
        if (!tienePermisoLegado()) return
        File(carpetaLegada(), nombre).delete()
    }

    /**
     * Si puede haber copias de antes. Falso solo cuando se sabe que no: la
     * carpeta Valtiq no existe. La carpeta Android existe en todo
     * dispositivo; si la app no la ve, tampoco puede ver la de Valtiq y no se
     * sabe, así que se responde que sí.
     */
    @Suppress("DEPRECATION")
    private fun puedeHaberCopias(): Boolean {
        if (arbol() != null) return listar().isNotEmpty()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q && tienePermisoLegado()) {
            return !carpetaLegada().list().isNullOrEmpty()
        }
        val seVe = File(Environment.getExternalStorageDirectory(), "Android").isDirectory
        return !seVe || carpetaLegada().isDirectory
    }

    /** Documents/Valtiq como documento, para abrir ahí las pantallas del sistema. */
    private fun carpetaInicial(): Uri = DocumentsContract.buildDocumentUri(
        "com.android.externalstorage.documents",
        "primary:" + carpetaRelativa.trimEnd('/'),
    )

    /** Guarda [result] hasta que vuelva la pantalla del sistema. */
    private fun esperar(codigo: Int, result: MethodChannel.Result) {
        // Si quedó otra esperando, se responde como cancelada.
        pendiente?.let { (anterior, r) ->
            when (anterior) {
                PEDIR_CARPETA -> r.success("cancelado")
                PEDIR_PERMISO -> r.success(estadoPermiso())
                EXPORTAR -> r.success(false)
                else -> r.success(null)
            }
        }
        pendiente = codigo to result
    }

    /** Toma la respuesta guardada si es de [codigo]. */
    private fun tomar(codigo: Int): MethodChannel.Result? {
        val (guardado, result) = pendiente ?: return null
        if (guardado != codigo) return null
        pendiente = null
        return result
    }

    /** Abre la pantalla del sistema para dar acceso a Documents/Valtiq. */
    private fun pedirCarpeta(result: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, carpetaInicial())
            }
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
        }
        esperar(PEDIR_CARPETA, result)
        activity.startActivityForResult(intent, PEDIR_CARPETA)
    }

    /**
     * Selector de archivos del sistema, abierto en Documents/Valtiq (Android
     * 8+). Devuelve el contenido del archivo elegido, o null si se cancela.
     */
    private fun elegirCopia(result: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // Algunos exploradores marcan los .json con otro tipo.
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("application/json", "application/octet-stream", "text/plain"),
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(DocumentsContract.EXTRA_INITIAL_URI, carpetaInicial())
            }
        }
        esperar(ELEGIR_COPIA, result)
        activity.startActivityForResult(intent, ELEGIR_COPIA)
    }

    /**
     * Pantalla "Guardar en" del sistema: el usuario elige dónde queda el
     * archivo (Descargas, Drive...). Devuelve false si se cancela.
     *
     * Mientras tanto los datos esperan en un archivo privado de la app:
     * Android puede cerrarla con esa pantalla abierta, y al volver hay que
     * poder terminar.
     */
    private fun exportar(nombre: String, datos: ByteArray, result: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, nombre)
        }
        trabajo.execute {
            val error = runCatching { porExportar.writeBytes(datos) }.exceptionOrNull()
            principal.post {
                if (error != null) {
                    porExportar.delete()
                    result.error("respaldos", error.message, null)
                } else {
                    esperar(EXPORTAR, result)
                    activity.startActivityForResult(intent, EXPORTAR)
                }
            }
        }
    }

    /**
     * Escribe lo exportado en [destino]. Si no se puede, no deja ahí un
     * archivo vacío ni a medias, que pasaría por una copia buena.
     */
    private fun terminarExportacion(destino: Uri) {
        // Recién creado está vacío; si eligió uno que ya existía, se respeta
        // hasta empezar a escribirlo.
        var sobra = runCatching { tamano(destino) }.getOrNull() == 0L
        try {
            porExportar.inputStream().use { datos ->
                // "wt": lo que tuviera el archivo se reemplaza entero.
                val salida = resolver.openOutputStream(destino, "wt")!!
                sobra = true
                escribir(salida, datos)
            }
        } catch (e: Exception) {
            if (sobra) runCatching { DocumentsContract.deleteDocument(resolver, destino) }
            throw e
        } finally {
            porExportar.delete()
        }
    }

    private fun tamano(uri: Uri): Long? = resolver.query(
        uri,
        arrayOf(OpenableColumns.SIZE),
        null,
        null,
        null,
    )?.use { if (it.moveToFirst() && !it.isNull(0)) it.getLong(0) else null }

    /**
     * Responde con un mensaje del sistema cuando Android cerró la app
     * mientras se elegía el lugar: la pantalla que esperaba ya no existe.
     */
    private val conMensaje = object : MethodChannel.Result {
        override fun success(respuesta: Any?) = mostrar("Datos exportados")

        override fun error(codigo: String, mensaje: String?, detalles: Any?) =
            mostrar("No se pudo exportar los datos. Intenta de nuevo.")

        override fun notImplemented() = Unit

        private fun mostrar(texto: String) =
            Toast.makeText(activity, texto, Toast.LENGTH_LONG).show()
    }

    /** True si el resultado era de este canal. */
    fun alResultado(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == EXPORTAR) {
            val result = tomar(EXPORTAR)
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                porExportar.delete()
                result?.success(false)
            } else {
                enSegundoPlano(result ?: conMensaje) {
                    terminarExportacion(uri)
                    true
                }
            }
            return true
        }
        if (requestCode == ELEGIR_COPIA) {
            val result = tomar(ELEGIR_COPIA) ?: return true
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                result.success(null)
            } else {
                enSegundoPlano(result) { resolver.openInputStream(uri)?.use { it.readBytes() } }
            }
            return true
        }
        if (requestCode != PEDIR_CARPETA) return false
        val result = tomar(PEDIR_CARPETA)
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result?.success("cancelado")
            return true
        }
        if (!esLaDeValtiq(uri)) {
            result?.success("otraCarpeta")
            return true
        }
        val banderas = Intent.FLAG_GRANT_READ_URI_PERMISSION or
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        resolver.takePersistableUriPermission(uri, banderas)
        prefs.getString(K_ARBOL, null)?.let { anterior ->
            if (anterior != uri.toString()) {
                runCatching { resolver.releasePersistableUriPermission(Uri.parse(anterior), banderas) }
            }
        }
        prefs.edit().putString(K_ARBOL, uri.toString()).apply()
        result?.success("concedido")
        return true
    }

    /**
     * Desde que hay acceso a una carpeta, las copias se guardan en ella: en
     * otra distinta no se encontrarían al reinstalar. Al entrar por el atajo
     * "Documentos" de algunos celulares, la misma carpeta se llama "home:". El
     * almacenamiento no distingue mayúsculas de minúsculas.
     */
    private fun esLaDeValtiq(arbol: Uri): Boolean =
        arbol.authority == carpetaInicial().authority &&
            DocumentsContract.getTreeDocumentId(arbol).lowercase() in
            listOf("primary:documents/valtiq", "home:valtiq")

    /** "concedido", "pedir" o "bloqueado" (negado con "No volver a preguntar"). */
    private fun estadoPermiso(): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q || tienePermisoLegado()) {
            return "concedido"
        }
        val yaPedido = prefs.getBoolean(K_PERMISO_PEDIDO, false)
        return if (yaPedido &&
            !activity.shouldShowRequestPermissionRationale(PERMISO_LEGADO)
        ) {
            "bloqueado"
        } else {
            "pedir"
        }
    }

    private fun pedirPermiso(result: MethodChannel.Result) {
        if (estadoPermiso() == "concedido") {
            result.success("concedido")
            return
        }
        prefs.edit().putBoolean(K_PERMISO_PEDIDO, true).apply()
        esperar(PEDIR_PERMISO, result)
        activity.requestPermissions(arrayOf(PERMISO_LEGADO), PEDIR_PERMISO)
    }

    /** True si el resultado era de este canal. */
    fun alPermiso(requestCode: Int): Boolean {
        if (requestCode != PEDIR_PERMISO) return false
        tomar(PEDIR_PERMISO)?.success(estadoPermiso())
        return true
    }

    /**
     * El acceso a la carpeta dado por el usuario, si sigue vigente y la
     * carpeta existe. Si un gestor de archivos la borra o la renombra, el
     * acceso queda pero todo falla; con null, guardar, listar, leer y borrar
     * van juntos por MediaStore, que la vuelve a crear.
     */
    private fun arbol(): Uri? {
        val uri = Uri.parse(prefs.getString(K_ARBOL, null) ?: return null)
        return uri.takeIf {
            resolver.persistedUriPermissions.any { p -> p.uri == uri && p.isWritePermission } &&
                existe(uri)
        }
    }

    private fun existe(arbol: Uri): Boolean = resolver.query(
        DocumentsContract.buildDocumentUriUsingTree(
            arbol,
            DocumentsContract.getTreeDocumentId(arbol),
        ),
        arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID),
        null,
        null,
        null,
    )?.use { it.moveToFirst() } ?: false

    /**
     * Android 10+: los archivos que se ven, por su nombre. Con acceso a la
     * carpeta ([arbol]), todos; sin él, los que creó esta instalación.
     */
    private fun archivos(arbol: Uri?): Map<String, Uri> =
        if (arbol != null) hijosDelArbol(arbol) else propios()

    private fun quitar(uri: Uri) {
        if (uri.authority == MediaStore.AUTHORITY) {
            resolver.delete(uri, null, null)
        } else {
            DocumentsContract.deleteDocument(resolver, uri)
        }
    }

    /** El nombre con que quedó: puede llevar un " (1)" que no se pidió. */
    private fun nombreDe(uri: Uri): String? = resolver.query(
        uri,
        arrayOf(OpenableColumns.DISPLAY_NAME),
        null,
        null,
        null,
    )?.use { if (it.moveToFirst()) it.getString(0) else null }

    private fun crearEnArbol(arbol: Uri, nombre: String): Uri = DocumentsContract.createDocument(
        resolver,
        DocumentsContract.buildDocumentUriUsingTree(
            arbol,
            DocumentsContract.getTreeDocumentId(arbol),
        ),
        "application/json",
        nombre,
    ) ?: throw IllegalStateException("no se pudo crear $nombre")

    private fun hijosDelArbol(arbol: Uri): Map<String, Uri> {
        val hijos = DocumentsContract.buildChildDocumentsUriUsingTree(
            arbol,
            DocumentsContract.getTreeDocumentId(arbol),
        )
        val mapa = mutableMapOf<String, Uri>()
        resolver.query(
            hijos,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            ),
            null,
            null,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                mapa[cursor.getString(1)] =
                    DocumentsContract.buildDocumentUriUsingTree(arbol, cursor.getString(0))
            }
        }
        return mapa
    }

    /**
     * Crea el archivo en MediaStore. Si se borró por fuera de Android (un
     * gestor de archivos que no avisa), su registro sigue en MediaStore y la
     * creación choca con él; escanear la carpeta borra los registros
     * huérfanos y se reintenta una vez.
     */
    private fun crear(nombre: String): Uri {
        val valores = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, nombre)
            put(MediaStore.MediaColumns.MIME_TYPE, "application/json")
            put(MediaStore.MediaColumns.RELATIVE_PATH, carpetaRelativa)
        }
        val uri = try {
            resolver.insert(coleccion(), valores)
        } catch (e: SQLiteConstraintException) {
            escanear(carpetaLegada())
            resolver.insert(coleccion(), valores)
        }
        return uri ?: throw IllegalStateException("MediaStore no creó el archivo")
    }

    /** Pide a Android revisar la ruta y espera la respuesta (hasta 10 s). */
    private fun escanear(archivo: File) {
        val listo = CountDownLatch(1)
        MediaScannerConnection.scanFile(activity, arrayOf(archivo.path), null) { _, _ ->
            listo.countDown()
        }
        listo.await(10, TimeUnit.SECONDS)
    }

    private fun coleccion(): Uri =
        MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    private fun propios(): Map<String, Uri> {
        val mapa = mutableMapOf<String, Uri>()
        resolver.query(
            coleccion(),
            arrayOf(MediaStore.MediaColumns._ID, MediaStore.MediaColumns.DISPLAY_NAME),
            "${MediaStore.MediaColumns.RELATIVE_PATH}=?",
            arrayOf(carpetaRelativa),
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                mapa[cursor.getString(1)] =
                    ContentUris.withAppendedId(coleccion(), cursor.getLong(0))
            }
        }
        return mapa
    }

    @Suppress("DEPRECATION")
    private fun carpetaLegada(): File = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
        "Valtiq",
    )

    private fun tienePermisoLegado(): Boolean =
        activity.checkSelfPermission(PERMISO_LEGADO) == PackageManager.PERMISSION_GRANTED

    companion object {
        private const val PEDIR_CARPETA = 4101
        private const val PEDIR_PERMISO = 4102
        private const val ELEGIR_COPIA = 4103
        private const val EXPORTAR = 4104
        private const val K_ARBOL = "arbol"
        private const val K_ULTIMA = "ultima_copia"
        private const val K_PERMISO_PEDIDO = "permiso_pedido"
        private const val PERMISO_LEGADO = Manifest.permission.WRITE_EXTERNAL_STORAGE

        // Los archivos se leen y escriben fuera del hilo principal de Android y
        // de a uno, también entre la app y la ventana "Anotar gasto": dos
        // guardados seguidos no se pisan.
        private val trabajo: ExecutorService = Executors.newSingleThreadExecutor()

        /** Lo que se está exportando, mientras el usuario elige dónde. */
        fun porExportar(context: Context) = File(context.cacheDir, "por_exportar.json")
    }
}
