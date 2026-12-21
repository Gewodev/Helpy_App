package com.example.helpy_flutter

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "helpy/health_connect")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openHealthConnectSettings" -> result.success(openHealthConnectSettings())
                    "openHealthConnectPermissions" -> result.success(openHealthConnectPermissions())
                    "getInstalledVendorHealthApps" -> result.success(getInstalledVendorHealthApps())
                    "openVendorHealthApp" -> result.success(openVendorHealthApp())
                    else -> result.notImplemented()
                }
            }
    }

    private fun getInstalledVendorHealthApps(): List<String> {
        val candidates = mapOf(
            "com.hihonor.health" to "Honor Salud",
            "com.huawei.health" to "Huawei Salud",
            "com.sec.android.app.shealth" to "Samsung Health",
        )
        return candidates.entries.mapNotNull { (pkg, label) ->
            try {
                packageManager.getPackageInfo(pkg, 0)
                label
            } catch (_: Exception) {
                null
            }
        }
    }

    private fun openVendorHealthApp(): Boolean {
        val packages = listOf(
            "com.hihonor.health",
            "com.huawei.health",
            "com.sec.android.app.shealth",
        )
        for (pkg in packages) {
            try {
                val launch = packageManager.getLaunchIntentForPackage(pkg)
                if (launch != null) {
                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(launch)
                    return true
                }
            } catch (_: Exception) {
            }
        }
        return false
    }

    private fun openHealthConnectPermissions(): Boolean {
        val permIntents = listOf(
            Intent("android.health.connect.action.MANAGE_HEALTH_PERMISSIONS").apply {
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
            Intent("androidx.health.ACTION_MANAGE_HEALTH_PERMISSIONS").apply {
                putExtra(Intent.EXTRA_PACKAGE_NAME, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            },
        )
        for (intent in permIntents) {
            try {
                if (intent.resolveActivity(packageManager) != null) {
                    startActivity(intent)
                    return true
                }
            } catch (_: Exception) {
            }
        }
        return openHealthConnectSettings()
    }

    private fun openHealthConnectSettings(): Boolean {
        val actions = listOf(
            "android.health.connect.action.HEALTH_HOME_SETTINGS",
            "androidx.health.ACTION_HEALTH_CONNECT_SETTINGS",
            "android.settings.HEALTH_CONNECT_SETTINGS",
        )
        for (action in actions) {
            try {
                val intent = Intent(action).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                if (intent.resolveActivity(packageManager) != null) {
                    startActivity(intent)
                    return true
                }
            } catch (_: Exception) {
            }
        }
        return try {
            val storeIntent = Intent(
                Intent.ACTION_VIEW,
                Uri.parse("market://details?id=com.google.android.apps.healthdata"),
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(storeIntent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
