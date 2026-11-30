package com.example.trakto_route_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val secure = SecureSessionFile(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pe.trako.traktoroute.client/session_v2")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(secure.read())
                        "write" -> { secure.write(requireNotNull(call.arguments as? String)); result.success(null) }
                        "clear" -> { secure.clear(); result.success(null) }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) { result.error("SECURE_STORAGE", "Session storage unavailable", null) }
            }
    }
}
