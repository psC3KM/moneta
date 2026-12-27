
package com.personal.moneta

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.personal.moneta/app_icon"

        private val ICON_IDS = setOf(
            "01", "02", "03", "04",
            "05", "06", "07", "08"
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "setAppIcon" -> {
                    val iconId = call.argument<String>("iconId")

                    if (iconId == null || iconId !in ICON_IDS) {
                        result.error(
                            "INVALID_ICON",
                            "Unknown application icon",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {
                        setAppIcon(iconId)
                        result.success(true)
                    } catch (exception: Exception) {
                        result.error(
                            "ICON_CHANGE_FAILED",
                            exception.message,
                            null
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun setAppIcon(iconId: String) {
        val packageManager = packageManager

        // Сначала отключаем все альтернативные иконки,
        // кроме той, которую пользователь выбрал.
        ICON_IDS
            .filter { it != iconId }
            .forEach { id ->
                packageManager.setComponentEnabledSetting(
                    ComponentName(
                        this,
                        "$packageName.MainActivityAlias$id"
                    ),
                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP
                )
            }

        // Включаем выбранную иконку.
        packageManager.setComponentEnabledSetting(
            ComponentName(
                this,
                "$packageName.MainActivityAlias$iconId"
            ),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
    }
}
