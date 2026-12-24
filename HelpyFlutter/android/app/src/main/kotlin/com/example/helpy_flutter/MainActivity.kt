package com.example.helpy_flutter

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "helpy/screen_wake")
      .setMethodCallHandler { call, result ->
        if (call.method == "setKeepScreenOn") {
          val keepOn = call.arguments as? Boolean ?: false
          runOnUiThread {
            if (keepOn) {
              window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            } else {
              window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
          }
          result.success(null)
        } else {
          result.notImplemented()
        }
      }
  }
}
