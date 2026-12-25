package com.valtiq.valtiq

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// FlutterFragmentActivity (no FlutterActivity) porque local_auth necesita
// una FragmentActivity para mostrar el BiometricPrompt nativo de Android.
class MainActivity : FlutterFragmentActivity() {
    private var respaldos: RespaldosPublicos? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Arranque nuevo: ninguna pantalla del sistema va a volver con el
        // lugar para una exportación anterior.
        if (savedInstanceState == null) RespaldosPublicos.porExportar(this).delete()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        respaldos = RespaldosPublicos(this).also { it.registrar(flutterEngine) }
    }

    @Deprecated("Lo usa el acceso a la carpeta de respaldos")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (respaldos?.alResultado(requestCode, resultCode, data) != true) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (respaldos?.alPermiso(requestCode) != true) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }
}
