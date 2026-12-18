package com.arsene.muscuapp

import android.Manifest
import android.content.*
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val syncReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent == null) return
            channel?.invokeMethod("timerAction", mapOf(
                "action" to intent.getStringExtra("action"),
                "endAt" to intent.getLongExtra("endAt", 0L),
                "remainingMs" to intent.getLongExtra("remainingMs", 0L),
                "total" to intent.getIntExtra("total", 0),
                "paused" to intent.getBooleanExtra("paused", false)
            ))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ContextCompat.registerReceiver(this, syncReceiver,
            IntentFilter(RestTimerService.ACTION_SYNC), ContextCompat.RECEIVER_NOT_EXPORTED)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "muscuapp/rest_timer")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    requestNotificationPermission()
                    val intent = Intent(this, RestTimerService::class.java)
                        .setAction(RestTimerService.ACTION_START)
                        .putExtra("endAt", (call.argument<Number>("endAt")?.toLong() ?: 0L))
                        .putExtra("total", call.argument<Int>("total") ?: 90)
                    for (key in listOf("title", "doneTitle", "doneBody", "pauseLabel",
                        "resumeLabel", "stopLabel", "remainingSuffix")) {
                        intent.putExtra(key, call.argument<String>(key))
                    }
                    ContextCompat.startForegroundService(this, intent)
                    result.success(true)
                }
                "pause", "resume", "stop" -> {
                    val action = when (call.method) {
                        "pause" -> RestTimerService.ACTION_PAUSE
                        "resume" -> RestTimerService.ACTION_RESUME
                        else -> RestTimerService.ACTION_STOP
                    }
                    startService(Intent(this, RestTimerService::class.java).setAction(action)
                        .putExtra("notifyFlutter", false))
                    result.success(true)
                }
                "add" -> {
                    startService(Intent(this, RestTimerService::class.java)
                        .setAction(RestTimerService.ACTION_ADD)
                        .putExtra("seconds", call.argument<Int>("seconds") ?: 30))
                    result.success(true)
                }
                "openSettings" -> {
                    openSettings(call.argument<String>("target") ?: "notifications")
                    result.success(true)
                }
                "permissions" -> result.success(mapOf(
                    "notifications" to notificationsGranted(),
                    "overlay" to (Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this)),
                    "promoted" to canPostPromoted()
                ))
                else -> result.notImplemented()
            }
        }
    }

    private fun notificationsGranted(): Boolean =
        Build.VERSION.SDK_INT < 33 ||
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
                PackageManager.PERMISSION_GRANTED

    private fun requestNotificationPermission() {
        if (!notificationsGranted()) {
            ActivityCompat.requestPermissions(this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
        }
    }

    private fun canPostPromoted(): Boolean {
        if (Build.VERSION.SDK_INT < 36) return false
        return try {
            val manager = getSystemService(android.app.NotificationManager::class.java)
            val method = manager.javaClass.getMethod("canPostPromotedNotifications")
            method.invoke(manager) as? Boolean ?: false
        } catch (_: Throwable) { false }
    }

    private fun openSettings(target: String) {
        val intent = when (target) {
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                Uri.parse("package:$packageName"))
            "promoted" -> if (Build.VERSION.SDK_INT >= 36) {
                Intent("android.settings.APP_NOTIFICATION_PROMOTION_SETTINGS")
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            } else appNotificationSettings()
            "battery" -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"))
            else -> appNotificationSettings()
        }.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try { startActivity(intent) } catch (_: Throwable) {
            try {
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.parse("package:$packageName")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: Throwable) {}
        }
    }

    private fun appNotificationSettings(): Intent =
        if (Build.VERSION.SDK_INT >= 26) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"))
        }

    private fun sendVisibility(visible: Boolean) {
        try {
            startService(Intent(this, RestTimerService::class.java)
                .setAction(RestTimerService.ACTION_VISIBILITY)
                .putExtra("visible", visible))
        } catch (_: Throwable) {}
    }

    override fun onResume() {
        super.onResume()
        sendVisibility(true)
    }

    override fun onPause() {
        sendVisibility(false)
        super.onPause()
    }

    override fun onDestroy() {
        try { unregisterReceiver(syncReceiver) } catch (_: Throwable) {}
        super.onDestroy()
    }
}
