package com.valtiq.valtiq

import android.Manifest
import android.app.Activity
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
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.CountDownLatch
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

    // Los archivos se leen y escriben fuera del hilo principal de Android y
    // de a uno: dos guardados seguidos no se pisan.
    private val trabajo = Executors.newSingleThreadExecutor()
    private val principal = Handler(Looper.getMainLooper())
    // Respuesta que espera una pantalla del sistema, con su código de
    // petición.
    private var pendiente: Pair<Int, MethodChannel.Result>? = null
    // Contenido que se escribe cuando el usuario elige dónde exportar.
    private var porExportar: ByteArray? = null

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
            "necesitaCarpeta" -> result.success(
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && arbol() == null,
            )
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
        val arbol = arbol()
        if (arbol != null) {
            val uri = hijosDelArbol(arbol)[nombre] ?: DocumentsContract.createDocument(
                resolver,
                DocumentsContract.buildDocumentUriUsingTree(
                    arbol,
                    DocumentsContract.getTreeDocumentId(arbol),
                ),
                "application/json",
                nombre,
            ) ?: throw IllegalStateException("no se pudo crear $nombre")
            // "wt": reemplaza el contenido entero, no escribe encima.
            resolver.openOutputStream(uri, "wt")!!.use { it.write(datos) }
            return true
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val uri = buscar(nombre) ?: crear(nombre)
            resolver.openOutputStream(uri, "wt")!!.use { it.write(datos) }
            return true
        }
        if (!tienePermisoLegado()) return false
        val carpeta = carpetaLegada()
        carpeta.mkdirs()
        // Se escribe aparte y se renombra: un corte a mitad no deja el
        // respaldo del día a medias.
        val temporal = File(carpeta, "$nombre.tmp")
        temporal.writeBytes(datos)
        if (!temporal.renameTo(File(carpeta, nombre))) {
            temporal.delete()
            throw IllegalStateException("no se pudo renombrar $nombre")
        }
        return true
    }

    private fun listar(): List<String> {
        val arbol = arbol()
        if (arbol != null) return hijosDelArbol(arbol).keys.toList()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val nombres = mutableListOf<String>()
            resolver.query(
                coleccion(),
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                "${MediaStore.MediaColumns.RELATIVE_PATH}=?",
                arrayOf(carpetaRelativa),
                null,
            )?.use { cursor ->
                while (cursor.moveToNext()) nombres.add(cursor.getString(0))
            }
            return nombres
        }
        if (!tienePermisoLegado()) return emptyList()
        return carpetaLegada().list()?.toList() ?: emptyList()
    }

    private fun leer(nombre: String): ByteArray? {
        val arbol = arbol()
        val uri = when {
            arbol != null -> hijosDelArbol(arbol)[nombre]
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> buscar(nombre)
            else -> {
                if (!tienePermisoLegado()) return null
                val archivo = File(carpetaLegada(), nombre)
                return if (archivo.exists()) archivo.readBytes() else null
            }
        } ?: return null
        return resolver.openInputStream(uri)?.use { it.readBytes() }
    }

    private fun borrar(nombre: String) {
        val arbol = arbol()
        if (arbol != null) {
            hijosDelArbol(arbol)[nombre]?.let { DocumentsContract.deleteDocument(resolver, it) }
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            buscar(nombre)?.let { resolver.delete(it, null, null) }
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
                PEDIR_CARPETA -> r.success(false)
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
     */
    private fun exportar(nombre: String, datos: ByteArray, result: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, nombre)
        }
        esperar(EXPORTAR, result)
        porExportar = datos
        activity.startActivityForResult(intent, EXPORTAR)
    }

    /** True si el resultado era de este canal. */
    fun alResultado(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == EXPORTAR) {
            val datos = porExportar
            porExportar = null
            val result = tomar(EXPORTAR) ?: return true
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null || datos == null) {
                result.success(false)
            } else {
                enSegundoPlano(result) {
                    // "wt": si eligió un archivo que ya existía, lo reemplaza entero.
                    resolver.openOutputStream(uri, "wt")!!.use { it.write(datos) }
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
            result?.success(false)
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
        result?.success(true)
        return true
    }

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

    /** El acceso a la carpeta dado por el usuario, si sigue vigente. */
    private fun arbol(): Uri? {
        val uri = Uri.parse(prefs.getString(K_ARBOL, null) ?: return null)
        return uri.takeIf {
            resolver.persistedUriPermissions.any { p -> p.uri == uri && p.isWritePermission }
        }
    }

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
     * creación choca con él; escanear la ruta borra ese registro huérfano y
     * se reintenta una vez.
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
            escanear(File(carpetaLegada(), nombre))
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

    private fun buscar(nombre: String): Uri? {
        resolver.query(
            coleccion(),
            arrayOf(MediaStore.MediaColumns._ID),
            "${MediaStore.MediaColumns.RELATIVE_PATH}=? AND " +
                "${MediaStore.MediaColumns.DISPLAY_NAME}=?",
            arrayOf(carpetaRelativa, nombre),
            null,
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                return Uri.withAppendedPath(coleccion(), cursor.getLong(0).toString())
            }
        }
        return null
    }

    @Suppress("DEPRECATION")
    private fun carpetaLegada(): File = File(
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOCUMENTS),
        "Valtiq",
    )

    private fun tienePermisoLegado(): Boolean =
        activity.checkSelfPermission(PERMISO_LEGADO) == PackageManager.PERMISSION_GRANTED

    private companion object {
        const val PEDIR_CARPETA = 4101
        const val PEDIR_PERMISO = 4102
        const val ELEGIR_COPIA = 4103
        const val EXPORTAR = 4104
        const val K_ARBOL = "arbol"
        const val K_PERMISO_PEDIDO = "permiso_pedido"
        const val PERMISO_LEGADO = Manifest.permission.WRITE_EXTERNAL_STORAGE
    }
}
