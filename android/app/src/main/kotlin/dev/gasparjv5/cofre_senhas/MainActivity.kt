package dev.gasparjv5.cofre_senhas

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Bloqueia capturas de tela e pré-visualização no alternador de apps recentes.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
