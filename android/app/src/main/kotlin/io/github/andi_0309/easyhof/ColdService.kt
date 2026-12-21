package io.github.andi_0309.easyhof

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.Uri
import android.os.*
import org.json.JSONObject
import java.time.Instant
import java.util.UUID

class ColdService : Service() {
    companion object {
        private const val LIMIT_MS = 7200000L
        private const val TICKET = "startTicket"
        private class Start(val id: String, val reply: (String?) -> Unit)
        private var pending: Start? = null
        var instance: ColdService? = null
            private set
        internal var storageErrorId: String? = null
            private set

        internal fun storageFailed(id: String?) {
            storageErrorId = id ?: storageErrorId ?: UUID.randomUUID().toString()
        }

        private fun startProblem(c: Context): String? = try {
            when {
                instance != null || BreathingPulseService.instance != null -> "active"
                BreathingPulse.phoneTrainingActive(c) || BreathingPulse.remoteCold(c) != null -> "active"
                else -> null
            }
        } catch (_: Exception) {
            "coldStorage"
        }

        private fun complete(id: String?, error: String?) {
            val start = pending ?: return
            if (start.id != id) return
            pending = null
            start.reply(error)
        }

        // All launches and service callbacks run on the main looper. Reserve the slot
        // until onStartCommand has persisted the first checkpoint, not just queued an Intent.
        fun requestStart(c: Context, intent: Intent, reply: (String?) -> Unit) {
            if (pending != null) { reply("active"); return }
            startProblem(c)?.let { reply(it); return }
            val id = UUID.randomUUID().toString()
            pending = Start(id, reply)
            Handler(Looper.getMainLooper()).postDelayed({ complete(id, "coldStart") }, 8000)
            try {
                if (c.startForegroundService(intent.putExtra(TICKET, id)) == null) complete(id, "coldStart")
            } catch (_: Exception) {
                complete(id, "coldStart")
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var record: JSONObject
    val sessionId: String get() = record.getString("id")
    private var heart: HeartRateSource? = null
    private var wake: PowerManager.WakeLock? = null
    private val bootEpoch = System.currentTimeMillis() - SystemClock.elapsedRealtime()
    private var liveTick = 0
    private var startElapsed = 0L
    private var lastSample = 0L
    private var lastCheckpoint = 0L
    private var bpm: Int? = null
    private var status = "denied"
    private var german = true
    private fun elapsed() = (SystemClock.elapsedRealtime() - startElapsed).coerceIn(0L, LIMIT_MS)

    private val beat = object : Runnable {
        override fun run() {
            if (instance !== this@ColdService) return
            val elapsed = elapsed()
            record.put("durationMs", elapsed)
            if (elapsed >= LIMIT_MS) { finish(true); return }
            val goal = record.optInt("goalSeconds") * 1000L
            if (goal > 0 && elapsed >= goal && !record.optBoolean("goalReached")) {
                record.put("goalReached", true)
                runCatching { vibrate() }
            }
            if (elapsed - lastCheckpoint >= 5000) {
                if (!checkpoint()) { release(announceEnd = true); return }
                lastCheckpoint = elapsed
            }
            if (BreathingPulse.watch(this@ColdService)) {
                val live = snapshot().put("sentAt", System.currentTimeMillis())
                BreathingPulse.publishLive(this@ColdService, live)
                if (++liveTick % 5 == 0) BreathingPulse.publish(this@ColdService, live)
            } else if (++liveTick % 5 == 0) sendPulseRequest(false)
            runCatching { getSystemService(NotificationManager::class.java).notify(41, notification()) }
            handler.postDelayed(this, 1000)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "STOP") {
            if (instance === this && intent.data?.schemeSpecificPart == sessionId) finish(false)
            else if (instance !== this) stopSelfResult(startId)
            return START_NOT_STICKY
        }
        val ticket = intent?.getStringExtra(TICKET)
        if (intent == null || ticket != pending?.id) {
            // Null redelivery or an expired launch must never start a fresh timer.
            if (instance !== this) stopSelfResult(startId)
            return START_NOT_STICKY
        }
        val blocked = if (::record.isInitialized) "active" else startProblem(this)
        if (blocked != null) {
            complete(ticket, blocked)
            if (instance !== this) stopSelfResult(startId)
            return START_NOT_STICKY
        }
        if (!SessionStore.recoverCold(this)) {
            complete(ticket, "coldStorage")
            stopSelfResult(startId)
            return START_NOT_STICKY
        }
        val error = try { begin(intent, ticket ?: UUID.randomUUID().toString()) }
        catch (_: Exception) { "coldStart" }
        if (error != null) release(announceEnd = false)
        complete(ticket, error)
        return START_NOT_STICKY
    }

    private fun begin(intent: Intent, id: String): String? {
        val kind = intent.getStringExtra("kind") ?: "shower"
        val target = intent.getIntExtra("goalSeconds", 0)
        if (kind !in listOf("shower", "bath") || target !in 0..1800) return "coldStart"
        val temperature = if (intent.hasExtra("temperature")) intent.getDoubleExtra("temperature", Double.NaN) else null
        if (temperature != null && temperature !in -2.0..40.0) return "coldStart"
        german = intent.getStringExtra("language") != "en"
        val permission = if (Build.VERSION.SDK_INT >= 36) "android.permission.health.READ_HEART_RATE" else Manifest.permission.BODY_SENSORS
        var hasHr = BreathingPulse.watch(this) && intent.getBooleanExtra("heartRate", false) &&
            checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel("training", "Easy Hof", NotificationManager.IMPORTANCE_LOW))
        startElapsed = SystemClock.elapsedRealtime()
        record = JSONObject().put("id", id).put("kind", kind)
            .put("startedAt", Instant.now().toString()).put("durationMs", 0).put("goalSeconds", target)
            .put("goalReached", false).put("hrCount", 0).put("hrSum", 0)
        if (temperature != null) record.put("temperature", temperature)
        if (Build.VERSION.SDK_INT >= 34) {
            if (hasHr) {
                try { startForeground(41, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH) }
                catch (_: SecurityException) { hasHr = false }
            }
            if (!hasHr) startForeground(41, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else startForeground(41, notification())
        wake = (getSystemService(POWER_SERVICE) as PowerManager).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EasyHof:ColdSession")
        wake?.acquire(LIMIT_MS + 10000)
        if (!checkpoint()) return "coldStorage"
        instance = this
        storageErrorId = null
        if (hasHr) {
            try {
                heart = PlatformHeartRateSource(this, { rate, time -> acceptSample(rate, time) }, { next ->
                    status = next; if (next != "ok") bpm = null
                })
                heart?.start()
            } catch (_: Exception) { status = "unavailable" }
        }
        sendPulseRequest(false)
        handler.post(beat)
        return null
    }

    private fun notification(): Notification {
        // Distinct PendingIntent identity keeps a stale notification from stopping a later session.
        val command = Intent(this, ColdService::class.java).setAction("STOP").setData(Uri.fromParts("easyhof", sessionId, null))
        val stop = PendingIntent.getService(this, 1, command, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val secs = record.optLong("durationMs") / 1000
        return TrainingNotification.build(this, 41, "training",
            if (german) "Kältetraining läuft" else "Cold training running",
            "%d:%02d".format(secs / 60, secs % 60), stop, if (german) "Beenden" else "Finish")
    }

    private fun checkpoint(): Boolean = try {
        SessionStore.active(this, record)
        true
    } catch (_: Exception) {
        storageFailed(sessionId)
        false
    }

    fun snapshot(): JSONObject {
        val result = JSONObject(record.toString()).put("durationMs", elapsed())
        val fresh = bpm != null && SystemClock.elapsedRealtime() - lastSample < 30000
        result.put("bpm", if (fresh) bpm else JSONObject.NULL)
        result.put("hrStatus", if (!fresh && bpm != null) "stale" else status)
        if (!BreathingPulse.watch(this)) result.put("hrStatus", "watch")
        BreathingPulse.attachLive(this, result)
        return result
    }

    private fun sendPulseRequest(ended: Boolean) {
        if (BreathingPulse.watch(this)) return
        val request = JSONObject().put("id", sessionId).put("startedAt", record.getString("startedAt"))
            .put("kind", record.getString("kind")).put("elapsedMs", elapsed())
            .put("paused", false).put("ended", ended).put("sentAt", System.currentTimeMillis()).put("language", if (german) "de" else "en")
        BreathingPulse.sendRequest(this, request)
    }

    fun finish(interrupted: Boolean): Boolean {
        if (instance !== this) return false
        return try {
            record.put("durationMs", elapsed()).put("interrupted", interrupted).put("endedAt", Instant.now().toString())
            SessionStore.newSession(this, record, closeCold = true)
            true
        } catch (_: Exception) {
            storageFailed(sessionId)
            false
        } finally {
            release(announceEnd = true)
        }
    }

    private fun release(announceEnd: Boolean) {
        handler.removeCallbacks(beat)
        if (instance === this) instance = null
        runCatching { heart?.stop() }
        runCatching { if (wake?.isHeld == true) wake?.release() }
        if (announceEnd) runCatching {
            if (BreathingPulse.watch(this)) BreathingPulse.publish(this, snapshot().put("sentAt", System.currentTimeMillis()).put("ended", true))
            else sendPulseRequest(true)
        }
        runCatching { stopForeground(STOP_FOREGROUND_REMOVE) }
        stopSelf()
    }

    private fun acceptSample(rate: Int, time: Long) {
        if (instance !== this || time < startElapsed || time - lastSample < 1000 || time - startElapsed > LIMIT_MS) return
        lastSample = time; bpm = rate; status = "ok"
        val duration = time - startElapsed
        record.put("durationMs", maxOf(record.optLong("durationMs"), duration))
        val before = record.optJSONArray("hrSamples")?.length() ?: 0
        HeartRateTrace.append(record, duration, rate)
        if ((record.optJSONArray("hrSamples")?.length() ?: 0) > before) {
            val epochs = record.optJSONArray("hrEpochSamples") ?: org.json.JSONArray().also { record.put("hrEpochSamples", it) }
            epochs.put(org.json.JSONArray().put(bootEpoch + time).put(rate))
        }
        record.put("hrCount", record.optInt("hrCount") + 1).put("hrSum", record.optLong("hrSum") + rate)
        record.put("hrMin", minOf(record.optInt("hrMin", rate), rate)).put("hrMax", maxOf(record.optInt("hrMax", rate), rate))
    }

    private fun vibrate() {
        val settings = SessionStore.setting(this, null)
        if (settings.isNotBlank() && !JSONObject(settings).optBoolean("haptics", true)) return
        val vibrator = if (Build.VERSION.SDK_INT >= 31) getSystemService(VibratorManager::class.java).defaultVibrator
            else getSystemService(Vibrator::class.java)
        vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 600, 180, 600, 180, 900), intArrayOf(0, 255, 0, 255, 0, 255), -1))
    }

    override fun onDestroy() {
        if (instance === this) finish(true)
        super.onDestroy()
    }
}
