package com.example.helpy_flutter

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.helpy/launcher"
        ).setMethodCallHandler { call, result ->
            if (call.method == "openUrl") {
                val url = call.argument<String>("url")?.trim().orEmpty()
                if (!isAllowedMusicUrl(url)) {
                    result.success(false)
                    return@setMethodCallHandler
                }
                try {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun isAllowedMusicUrl(url: String): Boolean {
        if (url.startsWith("spotify:") && url.length > "spotify:".length && !url.contains(" ")) {
            return true
        }
        val uri = try {
            Uri.parse(url)
        } catch (_: Exception) {
            return false
        }
        return uri.scheme == "https" &&
            (uri.host == "open.spotify.com" || uri.host == "music.youtube.com")
    }
}
