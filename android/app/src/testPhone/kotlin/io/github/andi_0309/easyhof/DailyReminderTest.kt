package io.github.andi_0309.easyhof

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.ConscryptMode
import org.robolectric.shadows.ShadowAlarmManager
import java.time.ZonedDateTime

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
@ConscryptMode(ConscryptMode.Mode.OFF)
class DailyReminderTest {
    private val app get() = RuntimeEnvironment.getApplication()
    private val alarms get() = shadowOf(app.getSystemService(AlarmManager::class.java))
    private val manager get() = app.getSystemService(NotificationManager::class.java)
    private val notifications get() = shadowOf(manager).allNotifications

    @Before fun setup() {
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        ShadowAlarmManager.setAutoSchedule(false)
    }

    private fun fire(delayMs: Long = 0) {
        val alarm = requireNotNull(alarms.nextScheduledAlarm)
        val delivered = alarm.triggerAtMs + delayMs
        DailyReminder().receive(app, requireNotNull(shadowOf(alarm.operation).savedIntent.action), delivered)
        assertTrue(alarms.scheduledAlarms.single().triggerAtMs > delivered)
    }

    @Test fun offByDefaultAndOnlyOneLocalInexactAlarmAfterAnEdit() {
        val settings = """{"language":"en","haptics":true}"""
        SessionStore.setting(app, settings)
        val component = ComponentName(app, DailyReminder::class.java)
        val info = app.packageManager.getReceiverInfo(component, PackageManager.MATCH_DISABLED_COMPONENTS)
        assertFalse(info.enabled)
        assertFalse(info.exported)
        assertEquals(-1, DailyReminder.get(app))
        DailyReminder().onReceive(app, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertTrue(alarms.scheduledAlarms.isEmpty())
        assertThrows(IllegalArgumentException::class.java) { DailyReminder.set(app, 1440) }
        assertThrows(IllegalArgumentException::class.java) { DailyReminder.set(app, -2) }
        assertTrue(DailyReminder.set(app, 0))
        assertTrue(DailyReminder.set(app, 1439))
        assertEquals(PackageManager.COMPONENT_ENABLED_STATE_ENABLED, app.packageManager.getComponentEnabledSetting(component))
        assertEquals(1439, DailyReminder.get(app))
        assertEquals(settings, SessionStore.setting(app))
        val alarm = alarms.scheduledAlarms.single()
        assertEquals(AlarmManager.RTC_WAKEUP, alarm.type)
        assertEquals(600000L, alarm.windowLengthMs)
        assertEquals(0L, alarm.intervalMs)
        assertFalse(alarm.isAllowWhileIdle)
        assertTrue(alarm.triggerAtMs > System.currentTimeMillis())
        val pending = shadowOf(alarm.operation).savedIntent
        assertEquals(DailyReminder::class.java.name, pending.component!!.className)
        assertTrue(DailyReminder.set(app, -1))
        assertEquals(PackageManager.COMPONENT_ENABLED_STATE_DEFAULT, app.packageManager.getComponentEnabledSetting(component))
        assertEquals(-1, DailyReminder.get(app))
        DailyReminder().onReceive(app, pending)
        assertTrue(alarms.scheduledAlarms.isEmpty())
        assertTrue(notifications.isEmpty())
    }

    @Test fun noScheduleWithoutRuntimePermissionAppPermissionOrChannel() {
        shadowOf(app).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(DailyReminder.set(app, 480))
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        shadowOf(manager).setNotificationsEnabled(false)
        assertFalse(DailyReminder.set(app, 480))
        shadowOf(manager).setNotificationsEnabled(true)
        manager.createNotificationChannel(NotificationChannel(
            "daily_reminder", "Daily reminder", NotificationManager.IMPORTANCE_NONE
        ))
        assertFalse(DailyReminder.set(app, 480))
        assertTrue(alarms.scheduledAlarms.isEmpty())
        assertEquals(-1, DailyReminder.get(app))
    }

    @Test @Config(shadows = [ColdServiceTest.FailedWrite::class])
    fun rejectedReminderWritesCannotActivateOrReplaceAConfirmedTime() {
        val component = ComponentName(app, DailyReminder::class.java)
        ColdServiceTest.FailedWrite.failNext = true
        assertThrows(IllegalStateException::class.java) { DailyReminder.set(app, 480) }
        assertEquals(-1, DailyReminder.get(app))
        assertTrue(alarms.scheduledAlarms.isEmpty())
        assertEquals(PackageManager.COMPONENT_ENABLED_STATE_DEFAULT, app.packageManager.getComponentEnabledSetting(component))

        assertTrue(DailyReminder.set(app, 600))
        val original = alarms.scheduledAlarms.single().triggerAtMs
        for (minutes in listOf(720, -1)) {
            ColdServiceTest.FailedWrite.failNext = true
            assertThrows(IllegalStateException::class.java) { DailyReminder.set(app, minutes) }
            assertEquals(600, DailyReminder.get(app))
            assertEquals(original, alarms.scheduledAlarms.single().triggerAtMs)
            assertEquals(PackageManager.COMPONENT_ENABLED_STATE_ENABLED, app.packageManager.getComponentEnabledSetting(component))
        }
        assertTrue(DailyReminder.set(app, -1))
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    @Test fun permissionRevocationCancelsAnExistingReminder() {
        assertTrue(DailyReminder.set(app, 480))
        shadowOf(app).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertEquals(-1, DailyReminder.get(app))
        assertTrue(alarms.scheduledAlarms.isEmpty())
        assertTrue(DailyReminder.set(app, -1))
        shadowOf(app.packageManager).setSystemFeature("android.hardware.type.watch", true)
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertFalse(DailyReminder.set(app, 480))
        assertTrue(alarms.scheduledAlarms.isEmpty())
    }

    @Test fun bootTimeAndZoneChangesRestoreWithoutPostingAndChangedLanguageAppliesAtDelivery() {
        SessionStore.setting(app, """{"language":"en"}""")
        assertTrue(DailyReminder.set(app, 480))
        for (action in listOf(Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_MY_PACKAGE_REPLACED)) {
            alarms.nextScheduledAlarm
            assertTrue(alarms.scheduledAlarms.isEmpty())
            DailyReminder().onReceive(app, Intent(action))
            assertEquals(1, alarms.scheduledAlarms.size)
            assertTrue(notifications.isEmpty())
        }
        SessionStore.setting(app, """{"language":"de"}""")
        fire()
        val notification = notifications.single()
        assertEquals("Nimm dir einen Moment für dich.", notification.extras.getString(Notification.EXTRA_TEXT))
        assertTrue(notification.flags and Notification.FLAG_LOCAL_ONLY != 0)
        assertTrue(notification.flags and Notification.FLAG_AUTO_CANCEL != 0)
        val open = shadowOf(notification.contentIntent).savedIntent
        assertEquals(MainActivity::class.java.name, open.component!!.className)
        assertNull(open.extras)
        assertTrue(alarms.scheduledAlarms.single().triggerAtMs > System.currentTimeMillis())
        assertTrue(DailyReminder.set(app, -1))
        assertTrue(notifications.isEmpty())
    }

    @Test fun guidanceAndLongDelaysSkipOnlyTheAffectedDay() {
        SessionStore.setting(app, """{"language":"en"}""")
        assertTrue(DailyReminder.set(app, 480))
        val controller = Robolectric.buildActivity(Activity::class.java).setup()
        DailyReminder.guidance(controller.get(), true)
        fire()
        assertTrue(notifications.isEmpty())
        DailyReminder.guidance(controller.get(), false)
        controller.pause().stop().destroy()
        fire(2 * 60 * 60 * 1000L)
        assertTrue(notifications.isEmpty())
        fire(5 * 60 * 1000L)
        assertEquals("Take a moment for yourself.", notifications.single().extras.getString(Notification.EXTRA_TEXT))
        assertEquals(1, alarms.scheduledAlarms.size)
    }

    @Test fun earlyDeliveriesAndActiveColdSessionsOnTheWatchDoNotNotify() {
        assertTrue(DailyReminder.set(app, 480))
        val alarm = alarms.scheduledAlarms.single()
        val action = requireNotNull(shadowOf(alarm.operation).savedIntent.action)
        DailyReminder().receive(app, action, alarm.triggerAtMs - 1)
        assertTrue(notifications.isEmpty())
        assertEquals(alarm.triggerAtMs, alarms.scheduledAlarms.single().triggerAtMs)
        BreathingPulse.receivePulse(app, JSONObject()
            .put("id", "active-shower").put("kind", "shower")
            .put("durationMs", 10000).put("sentAt", System.currentTimeMillis())
            .put("liveOnly", true).put("hrCount", 0).put("hrSum", 0))
        assertNotNull(BreathingPulse.remoteCold(app))
        fire()
        assertTrue(notifications.isEmpty())
    }

    @Test fun dailyLocalTimeSurvivesMidnightAndBothDaylightSavingTransitions() {
        fun next(minutes: Int, now: String) = DailyReminder.nextTime(minutes, ZonedDateTime.parse(now))
        assertEquals(ZonedDateTime.parse("2027-01-01T00:00Z"), next(0, "2026-12-31T23:59Z"))
        val gap = next(150, "2026-03-29T01:30+01:00[Europe/Berlin]")
        assertEquals(ZonedDateTime.parse("2026-03-29T03:30+02:00[Europe/Berlin]"), gap)
        assertEquals(ZonedDateTime.parse("2026-03-30T02:30+02:00[Europe/Berlin]"),
            DailyReminder.nextTime(150, gap))
        // Do not fire again at the second 02:30 when the clock goes back.
        assertEquals(ZonedDateTime.parse("2026-10-26T02:30+01:00[Europe/Berlin]"),
            next(150, "2026-10-25T02:05+01:00[Europe/Berlin]"))
    }
}
