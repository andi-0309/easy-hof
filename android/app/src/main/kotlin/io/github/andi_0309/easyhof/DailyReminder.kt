package io.github.andi_0309.easyhof

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import org.json.JSONException
import org.json.JSONObject
import java.lang.ref.WeakReference
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime
import java.util.Locale

/** Optional phone reminder. Neither its preferences nor its notification go to the watch. */
class DailyReminder : BroadcastReceiver() {
    companion object {
        private const val CHANNEL = "daily_reminder"
        private const val ID = 43
        private const val FIRE = "io.github.andi_0309.easyhof.DAILY_REMINDER"
        private const val WINDOW_MS = 10 * 60 * 1000L
        private const val MAX_DELAY_MS = 60 * 60 * 1000L
        private var guidedActivity: WeakReference<Activity>? = null

        private fun prefs(c: Context) = c.getSharedPreferences("phone_reminder", Context.MODE_PRIVATE)

        // The channel reports storage failures, so retain the synchronous commit result.
        private fun save(c: Context, minutes: Int, due: Long): Boolean {
            val editor = prefs(c).edit()
            if (minutes == -1) editor.clear()
            else editor.putInt("minutes", minutes).putLong("due", due)
            return editor.commit()
        }

        fun guidance(activity: Activity, active: Boolean) {
            guidedActivity = if (active) WeakReference(activity) else null
        }

        private fun inSession(c: Context): Boolean {
            val activity = guidedActivity?.get()
            return (activity != null && !activity.isDestroyed && !activity.isFinishing) ||
                ColdService.instance != null || BreathingPulseService.instance != null ||
                BreathingPulse.remoteCold(c) != null
        }

        private fun german(c: Context): Boolean {
            val settings = SessionStore.setting(c)
            val language = try {
                if (settings.isBlank()) null else JSONObject(settings).optString("language")
            } catch (_: JSONException) {
                null
            }
            return when (language) {
                "de" -> true
                "en" -> false
                else -> Locale.getDefault().language == "de"
            }
        }

        private fun allowed(c: Context): Boolean {
            if (Build.VERSION.SDK_INT >= 33 &&
                c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
            ) return false
            val manager = c.getSystemService(NotificationManager::class.java)
            if (!manager.areNotificationsEnabled()) return false
            val name = if (german(c)) "Tägliche Erinnerung" else "Daily reminder"
            manager.createNotificationChannel(NotificationChannel(CHANNEL, name, NotificationManager.IMPORTANCE_DEFAULT))
            val channel = manager.getNotificationChannel(CHANNEL) ?: return false
            return channel.importance != NotificationManager.IMPORTANCE_NONE
        }

        // Avoid starting the app on boot or clock changes unless the user opted in.
        private fun receiverEnabled(c: Context, enabled: Boolean) {
            val component = ComponentName(c, DailyReminder::class.java)
            val state = if (enabled) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                else PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
            if (c.packageManager.getComponentEnabledSetting(component) != state) {
                c.packageManager.setComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
            }
        }

        private fun operation(c: Context, flags: Int) = PendingIntent.getBroadcast(
            c, ID, Intent(c, DailyReminder::class.java).setAction(FIRE),
            PendingIntent.FLAG_IMMUTABLE or flags
        )

        // Resolve the original wall-clock time afresh every day, including after a DST gap.
        internal fun nextTime(minutes: Int, now: ZonedDateTime): ZonedDateTime {
            val time = LocalTime.of(minutes / 60, minutes % 60)
            val date = now.toLocalDate()
            val today = date.atTime(time).atZone(now.zone)
            return if (today.isAfter(now)) today else date.plusDays(1).atTime(time).atZone(now.zone)
        }

        private fun schedule(c: Context, minutes: Int, nowMs: Long = System.currentTimeMillis()) {
            val now = Instant.ofEpochMilli(nowMs).atZone(ZoneId.systemDefault())
            val due = nextTime(minutes, now).toInstant().toEpochMilli()
            update(c, minutes, due)
        }

        private fun applyAlarm(c: Context, due: Long) {
            val manager = c.getSystemService(AlarmManager::class.java)
            if (due == 0L) {
                operation(c, PendingIntent.FLAG_NO_CREATE)?.let { alarm ->
                    manager.cancel(alarm)
                    alarm.cancel()
                }
                receiverEnabled(c, false)
            } else {
                receiverEnabled(c, true)
                val alarm = checkNotNull(operation(c, PendingIntent.FLAG_UPDATE_CURRENT))
                manager.setWindow(AlarmManager.RTC_WAKEUP, due, WINDOW_MS, alarm)
            }
        }

        private fun update(c: Context, minutes: Int, due: Long) {
            val settings = prefs(c)
            val previousMinutes = settings.getInt("minutes", -1)
            val previousDue = settings.getLong("due", 0)
            try {
                check(save(c, minutes, due)) { "Could not save reminder" }
                applyAlarm(c, due)
            } catch (e: Exception) {
                // A failed commit can leave the attempted time in memory. Restore both
                // keys before get() can re-arm an unconfirmed reminder. Do not retry
                // an expired alarm immediately if its daily rollover failed.
                runCatching { save(c, previousMinutes, previousDue) }
                runCatching { applyAlarm(c, if (previousDue > System.currentTimeMillis()) previousDue else 0L) }
                throw e
            }
        }

        private fun disable(c: Context) {
            update(c, -1, 0)
            c.getSystemService(NotificationManager::class.java).cancel(ID)
        }

        fun get(c: Context): Int {
            if (BreathingPulse.watch(c)) return -1
            val minutes = prefs(c).getInt("minutes", -1)
            if (minutes == -1) return -1
            if (!allowed(c)) {
                disable(c)
                return -1
            }
            // Android can remove the app's PendingIntents after a force stop.
            if (operation(c, PendingIntent.FLAG_NO_CREATE) == null) schedule(c, minutes)
            return minutes
        }

        fun set(c: Context, minutes: Int): Boolean {
            require(minutes in -1..1439) { "Invalid reminder time" }
            if (BreathingPulse.watch(c)) return false
            if (minutes == -1) {
                disable(c)
            } else {
                if (!allowed(c)) {
                    disable(c)
                    return false
                }
                schedule(c, minutes)
                c.getSystemService(NotificationManager::class.java).cancel(ID)
            }
            return true
        }

        private fun show(c: Context) {
            val open = PendingIntent.getActivity(
                c, ID, Intent(c, MainActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            val message = if (german(c)) "Nimm dir einen Moment für dich." else "Take a moment for yourself."
            val notification = Notification.Builder(c, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_cold)
                .setCategory(Notification.CATEGORY_REMINDER)
                .setVisibility(Notification.VISIBILITY_PRIVATE)
                .setLocalOnly(true)
                .setContentTitle("Easy Hof")
                .setContentText(message)
                .setContentIntent(open)
                .setAutoCancel(true)
                .build()
            c.getSystemService(NotificationManager::class.java).notify(ID, notification)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        try {
            receive(context, intent.action ?: return, System.currentTimeMillis())
        } catch (e: Exception) {
            Log.w("EasyHof", "Daily reminder unavailable", e)
        }
    }

    internal fun receive(context: Context, action: String, now: Long) {
        if (BreathingPulse.watch(context)) return
        val settings = prefs(context)
        val minutes = settings.getInt("minutes", -1)
        if (minutes == -1) return
        if (!allowed(context)) {
            disable(context)
            return
        }
        when (action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> schedule(context, minutes, now)
            FIRE -> {
                val due = settings.getLong("due", 0)
                if (now < due) return // An older alarm was already queued before a change.
                schedule(context, minutes, now)
                // Skip stale deliveries after extended idle and never interrupt a session.
                if (now - due <= MAX_DELAY_MS && !inSession(context)) show(context)
            }
        }
    }
}
