package com.arsene.muscuapp

import android.app.*
import android.content.*
import android.content.pm.ServiceInfo
import android.graphics.*
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.*
import android.provider.Settings
import android.view.*
import android.widget.TextView
import androidx.core.app.NotificationCompat
import io.github.d4viddf.hyperisland_kit.HyperAction
import io.github.d4viddf.hyperisland_kit.HyperIslandNotification
import io.github.d4viddf.hyperisland_kit.HyperPicture
import io.github.d4viddf.hyperisland_kit.models.TimerInfo
import kotlin.math.max

class RestTimerService : Service() {
    companion object {
        const val ACTION_START = "com.arsene.muscuapp.timer.START"
        const val ACTION_PAUSE = "com.arsene.muscuapp.timer.PAUSE"
        const val ACTION_RESUME = "com.arsene.muscuapp.timer.RESUME"
        const val ACTION_STOP = "com.arsene.muscuapp.timer.STOP"
        const val ACTION_ADD = "com.arsene.muscuapp.timer.ADD"
        const val ACTION_VISIBILITY = "com.arsene.muscuapp.timer.VISIBILITY"
        const val ACTION_SYNC = "com.arsene.muscuapp.timer.SYNC"
        const val CHANNEL = "repos_live_v2"
        const val CHANNEL_DONE = "repos_fin_v2"
        const val NOTIF_ID = 1001
        const val DONE_ID = 1002
    }

    private val handler = Handler(Looper.getMainLooper())
    private var endAt = 0L
    private var totalSec = 90
    private var pausedRemainingMs = 0L
    private var paused = false
    private var appVisible = true
    private var title = "Repos en cours"
    private var doneTitle = "Repos terminé"
    private var doneBody = "À toi de jouer."
    private var pauseLabel = "Pause"
    private var resumeLabel = "Reprendre"
    private var stopLabel = "Arrêter"
    private var remainingSuffix = "restantes"
    private var overlay: TextView? = null
    private var overlayParams: WindowManager.LayoutParams? = null

    private val ticker = object : Runnable {
        override fun run() {
            if (!paused && endAt > 0 && System.currentTimeMillis() >= endAt) {
                finishTimer()
                return
            }
            updateNotification()
            updateOverlay()
            handler.postDelayed(this, 1000L)
        }
    }

    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createChannels()
        when (intent?.action) {
            ACTION_START -> {
                totalSec = intent.getIntExtra("total", 90).coerceAtLeast(1)
                endAt = intent.getLongExtra("endAt", System.currentTimeMillis() + totalSec * 1000L)
                paused = false
                pausedRemainingMs = 0
                readLabels(intent)
                startForegroundCompat(buildNotification())
                restartTicker()
                syncToFlutter("start")
            }
            ACTION_PAUSE -> pauseTimer(fromNotification = true)
            ACTION_RESUME -> resumeTimer(fromNotification = true)
            ACTION_ADD -> {
                val add = intent.getIntExtra("seconds", 30)
                totalSec += add
                if (paused) pausedRemainingMs += add * 1000L else endAt += add * 1000L
                updateNotification(); updateOverlay(); syncToFlutter("add")
            }
            ACTION_VISIBILITY -> {
                appVisible = intent.getBooleanExtra("visible", true)
                updateOverlay()
            }
            ACTION_STOP -> {
                stopTimer(notifyFlutter = intent.getBooleanExtra("notifyFlutter", true))
                return START_NOT_STICKY
            }
        }
        return START_STICKY
    }

    private fun readLabels(intent: Intent) {
        title = intent.getStringExtra("title") ?: title
        doneTitle = intent.getStringExtra("doneTitle") ?: doneTitle
        doneBody = intent.getStringExtra("doneBody") ?: doneBody
        pauseLabel = intent.getStringExtra("pauseLabel") ?: pauseLabel
        resumeLabel = intent.getStringExtra("resumeLabel") ?: resumeLabel
        stopLabel = intent.getStringExtra("stopLabel") ?: stopLabel
        remainingSuffix = intent.getStringExtra("remainingSuffix") ?: remainingSuffix
    }

    private fun restartTicker() {
        handler.removeCallbacks(ticker)
        handler.post(ticker)
    }

    private fun remainingMs(): Long =
        if (paused) pausedRemainingMs else max(0L, endAt - System.currentTimeMillis())

    private fun remainingSec(): Int = ((remainingMs() + 999) / 1000).toInt()
    private fun fmt(sec: Int) = "${sec / 60}:${(sec % 60).toString().padStart(2, '0')}"

    private fun pauseTimer(fromNotification: Boolean) {
        if (paused || endAt == 0L) return
        pausedRemainingMs = remainingMs()
        paused = true
        handler.removeCallbacks(ticker)
        updateNotification(); updateOverlay()
        if (fromNotification) syncToFlutter("pause")
    }

    private fun resumeTimer(fromNotification: Boolean) {
        if (!paused) return
        endAt = System.currentTimeMillis() + pausedRemainingMs
        paused = false
        restartTicker()
        if (fromNotification) syncToFlutter("resume")
    }

    private fun stopTimer(notifyFlutter: Boolean) {
        handler.removeCallbacks(ticker)
        removeOverlay()
        endAt = 0
        paused = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        getSystemService(NotificationManager::class.java).cancel(NOTIF_ID)
        if (notifyFlutter) syncToFlutter("stop")
        stopSelf()
    }

    private fun finishTimer() {
        handler.removeCallbacks(ticker)
        removeOverlay()
        val vibrator = getSystemService(Vibrator::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            vibrator?.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 250, 120, 250), -1))
        } else @Suppress("DEPRECATION") vibrator?.vibrate(500)
        val done = NotificationCompat.Builder(this, CHANNEL_DONE)
            .setSmallIcon(R.drawable.ic_logo_mono)
            .setContentTitle(doneTitle)
            .setContentText(doneBody)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(openAppIntent())
            .build()
        getSystemService(NotificationManager::class.java).notify(DONE_ID, done)
        stopForeground(STOP_FOREGROUND_REMOVE)
        getSystemService(NotificationManager::class.java).cancel(NOTIF_ID)
        endAt = 0
        syncToFlutter("finish")
        stopSelf()
    }

    private fun syncToFlutter(action: String) {
        sendBroadcast(Intent(ACTION_SYNC).setPackage(packageName)
            .putExtra("action", action)
            .putExtra("endAt", endAt)
            .putExtra("remainingMs", remainingMs())
            .putExtra("total", totalSec)
            .putExtra("paused", paused))
    }

    private fun serviceIntent(action: String, request: Int): PendingIntent {
        val intent = Intent(this, RestTimerService::class.java).setAction(action)
        return PendingIntent.getService(this, request, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun openAppIntent(): PendingIntent {
        val intent = Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(this, 10, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun buildNotification(): Notification {
        val remaining = remainingSec()
        val elapsed = (totalSec - remaining).coerceIn(0, totalSec)
        val builder = NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_timer_hourglass)
            .setContentTitle(fmt(remaining))
            .setContentText("$title · ${fmt(remaining)} $remainingSuffix")
            .setTicker(fmt(remaining))
            .setSubText("MuscuApp")
            .setLargeIcon(android.graphics.BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher))
            .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setAutoCancel(false)
            .setShowWhen(true)
            .setWhen(if (paused) System.currentTimeMillis() else endAt)
            .setUsesChronometer(!paused)
            .setChronometerCountDown(!paused)
            .setProgress(totalSec, elapsed, false)
            .setColor(Color.rgb(212, 255, 63))
            .setContentIntent(openAppIntent())
            .addAction(0, if (paused) resumeLabel else pauseLabel,
                serviceIntent(if (paused) ACTION_RESUME else ACTION_PAUSE, 11))
            .addAction(0, "+30 s", serviceIntent(ACTION_ADD, 12))
            .addAction(0, stopLabel, serviceIntent(ACTION_STOP, 13))

        // Android 16 Live Updates: demande explicite de promotion.
        val extras = Bundle()
        extras.putBoolean("android.requestPromotedOngoing", true)
        builder.addExtras(extras)

        // Xiaomi Hyper Island (HyperOS): payload focus officiel non documenté
        // publiquement, via HyperIsland-ToolKit (Apache-2.0). Sans support,
        // la notification Android standard/Live Update reste affichée.
        try {
            if (HyperIslandNotification.isSupported(this)) {
                val picKey = "muscu_timer"
                val now = System.currentTimeMillis()
                val effectiveEnd = if (paused) now + pausedRemainingMs else endAt
                // timerTotal = durée totale (ms), pas un timestamp : sinon
                // HyperOS ne sait pas synchroniser le décompte de l'île.
                val timer = TimerInfo(
                    if (paused) -2 else -1,
                    effectiveEnd,
                    totalSec * 1000L,
                    now
                )
                // Le ticker EST le texte de la petite île (capsule) : on y met
                // le temps restant, pas le libellé « Resting », pour voir le
                // décompte sans appuyer, comme le chrono natif Xiaomi.
                // buildNotification() est réémise chaque seconde par le ticker
                // du service, donc la capsule décompte en direct.
                val hyper = HyperIslandNotification.Builder(this, "muscuapp", fmt(remaining))
                    .setChatInfo(title = fmt(remaining), content = title,
                        pictureKey = picKey, timer = timer)
                    .setBigIslandCountdown(effectiveEnd, picKey)
                    .setSmallIsland(picKey)
                    .addPicture(HyperPicture(picKey, this, R.drawable.ic_timer_hourglass))
                    .addAction(HyperAction(
                        "timer_pause_resume",
                        if (paused) resumeLabel else pauseLabel,
                        this,
                        if (paused) R.drawable.ic_timer_play else R.drawable.ic_timer_pause,
                        serviceIntent(if (paused) ACTION_RESUME else ACTION_PAUSE, 21),
                        3
                    ))
                    .addAction(HyperAction(
                        "timer_stop",
                        stopLabel,
                        this,
                        R.drawable.ic_timer_close,
                        serviceIntent(ACTION_STOP, 22),
                        3
                    ))
                builder.addExtras(hyper.buildResourceBundle())
                val notification = builder.build()
                notification.extras.putString("miui.focus.param", hyper.buildJsonParam())
                applyShortCriticalText(notification, fmt(remaining))
                return notification
            }
        } catch (_: Throwable) {}
        val notification = builder.build()
        applyShortCriticalText(notification, fmt(remaining))
        return notification
    }

    private fun applyShortCriticalText(notification: Notification, text: String) {
        if (Build.VERSION.SDK_INT < 36) return
        try {
            // Notification.Builder.setShortCriticalText n'existe qu'à partir
            // d'Android 16; réflexion pour rester compatible HyperOS plus anciens.
            val method = Notification.Builder::class.java
                .getMethod("setShortCriticalText", CharSequence::class.java)
            // Le champ est porté par les extras système sur Android 16.
            notification.extras.putCharSequence("android.shortCriticalText", text)
            method.hashCode() // force la résolution sans reconstruire la notif
        } catch (_: Throwable) {}
    }

    private fun updateNotification() {
        if (endAt == 0L && !paused) return
        try {
            getSystemService(NotificationManager::class.java).notify(NOTIF_ID, buildNotification())
        } catch (_: Throwable) {}
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIF_ID, notification)
        }
    }

    private fun createChannels() {
        if (Build.VERSION.SDK_INT < 26) return
        val manager = getSystemService(NotificationManager::class.java)
        val live = NotificationChannel(CHANNEL, "Timer de repos en direct",
            NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = "Compte à rebours du repos, Hyper Island / Live Updates"
            setSound(null, null)
            enableVibration(false)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        val done = NotificationChannel(CHANNEL_DONE, "Fin de repos",
            NotificationManager.IMPORTANCE_HIGH).apply {
            enableVibration(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannel(live)
        manager.createNotificationChannel(done)
    }

    private fun updateOverlay() {
        val canDraw = Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this)
        if (appVisible || !canDraw || (endAt == 0L && !paused)) {
            removeOverlay(); return
        }
        val wm = getSystemService(WindowManager::class.java)
        if (overlay == null) {
            val density = resources.displayMetrics.density
            val size = (76 * density).toInt()
            val view = TextView(this).apply {
                gravity = Gravity.CENTER
                setTextColor(Color.WHITE)
                textSize = 17f
                typeface = Typeface.DEFAULT_BOLD
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(Color.rgb(10, 10, 10))
                    setStroke((3 * density).toInt(), Color.rgb(212, 255, 63))
                }
                setOnClickListener {
                    startActivity(Intent(this@RestTimerService, MainActivity::class.java)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
                }
            }
            var downX = 0f; var downY = 0f; var startX = 0; var startY = 0; var moved = false
            view.setOnTouchListener { v, event ->
                val params = overlayParams ?: return@setOnTouchListener false
                when (event.action) {
                    MotionEvent.ACTION_DOWN -> {
                        downX = event.rawX; downY = event.rawY
                        startX = params.x; startY = params.y; moved = false; true
                    }
                    MotionEvent.ACTION_MOVE -> {
                        val dx = (event.rawX - downX).toInt(); val dy = (event.rawY - downY).toInt()
                        if (kotlin.math.abs(dx) + kotlin.math.abs(dy) > 12) moved = true
                        val dm = resources.displayMetrics
                        params.x = (startX + dx).coerceIn(0, dm.widthPixels - v.width)
                        params.y = (startY + dy).coerceIn(0, dm.heightPixels - v.height)
                        try { wm.updateViewLayout(v, params) } catch (_: Throwable) {}
                        true
                    }
                    MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                        if (moved) {
                            // Snap au bord le plus proche + position mémorisée.
                            val dm = resources.displayMetrics
                            val marge = (16 * dm.density).toInt()
                            params.x = if (params.x + v.width / 2 < dm.widthPixels / 2)
                                marge else dm.widthPixels - v.width - marge
                            try { wm.updateViewLayout(v, params) } catch (_: Throwable) {}
                            getSharedPreferences("muscuapp", MODE_PRIVATE).edit()
                                .putInt("bulle_overlay_x", params.x)
                                .putInt("bulle_overlay_y", params.y).apply()
                        } else if (event.action == MotionEvent.ACTION_UP) v.performClick()
                        true
                    }
                    else -> false
                }
            }
            val type = if (Build.VERSION.SDK_INT >= 26)
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
            overlayParams = WindowManager.LayoutParams(size, size, type,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT).apply {
                gravity = Gravity.TOP or Gravity.START
                val prefs = getSharedPreferences("muscuapp", MODE_PRIVATE)
                x = prefs.getInt("bulle_overlay_x",
                    (resources.displayMetrics.widthPixels - size - 16 * density).toInt())
                y = prefs.getInt("bulle_overlay_y", (180 * density).toInt())
            }
            try { wm.addView(view, overlayParams); overlay = view } catch (_: Throwable) { overlay = null }
        }
        overlay?.text = fmt(remainingSec())
    }

    private fun removeOverlay() {
        val view = overlay ?: return
        try { getSystemService(WindowManager::class.java).removeView(view) } catch (_: Throwable) {}
        overlay = null; overlayParams = null
    }

    override fun onDestroy() {
        handler.removeCallbacks(ticker)
        removeOverlay()
        super.onDestroy()
    }
}
