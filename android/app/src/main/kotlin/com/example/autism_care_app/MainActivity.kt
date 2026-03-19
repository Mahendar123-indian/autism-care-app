package com.example.autism_care_app

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val CHANNEL = "com.example.autism_care_app/settings"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                // ── Open battery optimization settings for this app ───────
                "openBatterySettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                            result.success(true)
                        } else {
                            val intent = Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS)
                            startActivity(intent)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        // Fallback to general battery settings
                        try {
                            val intent = Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS)
                            startActivity(intent)
                            result.success(true)
                        } catch (e2: Exception) {
                            result.error("ERROR", e2.message, null)
                        }
                    }
                }

                // ── Open notification settings for this app ───────────────
                "openNotificationSettings" -> {
                    try {
                        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            }
                        } else {
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                data = Uri.parse("package:$packageName")
                            }
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }

                // ── Open app settings page ────────────────────────────────
                "openAppSettings" -> {
                    try {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("ERROR", e.message, null)
                    }
                }

                // ── Open brand-specific autostart intent ──────────────────
                // Tries the given action string as a component or action.
                // Returns true if it opened, false if not found on this device.
                "openIntent" -> {
                    val action = call.argument<String>("action")
                    if (action == null) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    var opened = false

                    // Try as explicit component (package/class format)
                    if (action.contains("/")) {
                        try {
                            val parts    = action.split("/")
                            val intent   = Intent().apply {
                                component = ComponentName(parts[0], parts[1])
                                flags     = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            opened = true
                        } catch (_: Exception) {}
                    }

                    // Try as action string
                    if (!opened) {
                        try {
                            val intent = Intent(action).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                            opened = true
                        } catch (_: Exception) {}
                    }

                    // Fallback — open app details settings
                    if (!opened) {
                        try {
                            val intent = Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                            opened = true
                        } catch (_: Exception) {}
                    }

                    result.success(opened)
                }

                else -> result.notImplemented()
            }
        }
    }
}