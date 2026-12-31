package dev.milanko.dartcad

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dartcad/crash_note")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "install" -> {
                        CrashHandler.install(java.io.File(call.argument<String>("path")!!))
                        result.success(android.os.Build.VERSION.RELEASE)
                    }
                    "exit" -> {
                        val since = call.argument<Number>("since")!!.toLong()
                        val until = call.argument<Number>("until")!!.toLong()
                        val app = applicationContext
                        kotlin.concurrent.thread { result.success(nativeExit(app, since, until)) }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
