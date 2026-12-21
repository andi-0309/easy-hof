package io.github.andi_0309.easyhof

import android.Manifest
import android.content.Intent
import android.net.Uri
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.ConscryptMode
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.annotation.RealObject
import org.robolectric.shadow.api.Shadow
import org.robolectric.shadows.ShadowLooper
import java.util.concurrent.TimeUnit

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
@ConscryptMode(ConscryptMode.Mode.OFF)
class ColdServiceTest {
    private val app get() = RuntimeEnvironment.getApplication()
    private fun intent() = Intent(app, ColdService::class.java).putExtra("kind", "shower")
    private fun start(intent: Intent = intent()) =
        Robolectric.buildService(ColdService::class.java, intent).create().startCommand(0, 1)
    private fun phoneRequest(id: String) = JSONObject().put("id", id).put("kind", "breathing")
        .put("elapsedMs", 1000).put("startedAt", "2026-11-11T10:00:00Z").put("sentAt", System.currentTimeMillis())
    private fun pulse(id: String) = JSONObject().put("id", id).put("kind", "shower")
        .put("durationMs", 500L).put("sentAt", System.currentTimeMillis()).put("liveOnly", true)
        .put("hrCount", 0).put("hrSum", 0)

    @Test fun startWaitsForCheckpointAndRejectsDuplicateLaunches() {
        val command = intent()
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, command) { replies.add(it) }
        assertTrue(replies.isEmpty())
        ColdService.requestStart(app, intent()) { replies.add(it) }
        assertEquals("active", replies.single())
        val controller = start(command)
        val service = controller.get()
        assertEquals(listOf("active", null), replies)
        assertSame(service, ColdService.instance)
        assertEquals(service.sessionId, SessionStore.active(app)?.getString("id"))
        assertTrue(service.finish(false))
        assertFalse(service.finish(false))
        assertNull(SessionStore.active(app))
        assertEquals(1, SessionStore.all(app).size)
        controller.destroy()
    }

    @Test fun aTimedOutLaunchAndNullRedeliveryCannotStartAnOrphanTimer() {
        val command = intent()
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, command) { replies.add(it) }
        ShadowLooper.idleMainLooper(8100, TimeUnit.MILLISECONDS)
        val controller = start(command)
        controller.get().onStartCommand(null, 0, 2)
        assertEquals("coldStart", replies.single())
        assertNull(ColdService.instance)
        assertNull(SessionStore.active(app))
        controller.destroy()
    }

    @Test fun phoneSessionArrivingAfterLaunchWinsEvenWithoutSensorConsent() {
        shadowOf(app.packageManager).setSystemFeature("android.hardware.type.watch", true)
        val command = intent()
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, command) { replies.add(it) }
        BreathingPulse.receiveRequest(app, phoneRequest("new"))
        BreathingPulse.receiveRequest(app, phoneRequest("old").put("sentAt", 1).put("ended", true))
        val controller = start(command)
        assertEquals("active", replies.single())
        assertNull(ColdService.instance)
        assertNull(SessionStore.active(app))
        assertEquals("new", BreathingPulse.request(app)?.getString("id"))
        controller.destroy()
    }

    @Test fun aWaitingSensorServiceAlsoPreventsStartingCold() {
        shadowOf(app.packageManager).setSystemFeature("android.hardware.type.watch", true)
        shadowOf(app).grantPermissions(Manifest.permission.BODY_SENSORS)
        val other = Robolectric.buildService(BreathingPulseService::class.java).create().startCommand(0, 1)
        val controller = start()
        assertSame(other.get(), BreathingPulseService.instance)
        assertNull(ColdService.instance)
        controller.destroy()
        other.get().finish()
        other.destroy()
    }

    @Test fun aPhoneTimerDoesNotMistakeItsOwnPulseForASecondWorkout() {
        shadowOf(app.packageManager).setSystemFeature("android.hardware.type.watch", false)
        val controller = start()
        val local = controller.get()
        BreathingPulse.receivePulse(app, pulse(local.sessionId))
        assertNull(BreathingPulse.remoteCold(app))
        assertTrue(local.finish(false))
        assertNull(BreathingPulse.remoteCold(app))
        BreathingPulse.receivePulse(app, pulse("independent-watch"))
        BreathingPulse.receivePulse(app, pulse("stale").put("sentAt", 1).put("ended", true).put("liveOnly", false))
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, intent()) { replies.add(it) }
        assertEquals("active", replies.single())
        assertEquals("independent-watch", BreathingPulse.remoteCold(app)?.getString("id"))
        controller.destroy()
    }

    @Test fun deniedHeartRatePermissionNeverBlocksTheWatchTimer() {
        shadowOf(app.packageManager).setSystemFeature("android.hardware.type.watch", true)
        shadowOf(app).denyPermissions(Manifest.permission.BODY_SENSORS)
        val controller = start(intent().putExtra("heartRate", true))
        assertSame(controller.get(), ColdService.instance)
        assertEquals("denied", controller.get().snapshot().getString("hrStatus"))
        assertTrue(controller.get().finish(false))
        controller.destroy()
    }

    @Test fun rejectedForegroundLaunchDoesNotLeaveAPhantomTimer() {
        val command = intent()
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, command) { replies.add(it) }
        val controller = Robolectric.buildService(ColdService::class.java, command).create()
        shadowOf(controller.get()).setThrowInStartForeground(SecurityException("Denied"))
        controller.startCommand(0, 1)
        assertEquals("coldStart", replies.single())
        assertNull(ColdService.instance)
        assertNull(SessionStore.active(app))
        assertTrue(SessionStore.all(app).isEmpty())
        controller.destroy()
    }

    @Test fun delayedTwoHourLimitRemainsAValidPulseEndAndArchiveRecord() {
        val controller = start()
        org.robolectric.shadows.ShadowSystemClock.advanceBy(java.time.Duration.ofSeconds(7202))
        assertTrue(controller.get().finish(true))
        assertEquals(7200000L, SessionStore.all(app).single().getLong("durationMs"))
        assertNull(ColdService.instance)
        controller.destroy()
    }

    @Test fun onlyTheCurrentStopNotificationCanFinishTheSession() {
        val controller = start()
        val service = controller.get()
        val stop = shadowOf(shadowOf(service).lastForegroundNotification.actions.first().actionIntent).savedIntent
        service.onStartCommand(Intent(stop).setData(Uri.fromParts("easyhof", "old", null)), 0, 2)
        assertSame(service, ColdService.instance)
        service.onStartCommand(stop, 0, 3)
        assertNull(ColdService.instance)
        assertTrue(shadowOf(service).isForegroundStopped)
        assertEquals(1, SessionStore.all(app).size)
        controller.destroy()
    }

    @Test fun destructionProducesOneInterruptedSessionAndDoesNotRestart() {
        val controller = start()
        ShadowLooper.idleMainLooper(2400, TimeUnit.MILLISECONDS)
        controller.destroy()
        assertNull(ColdService.instance)
        val session = SessionStore.all(app).single()
        assertTrue(session.getBoolean("interrupted"))
        assertEquals(2400L, session.getLong("durationMs"))
        assertNull(SessionStore.active(app))
    }

    @Test fun aLegacyCheckpointCannotReplaceACompletedSessionOrTombstone() {
        val controller = start()
        val service = controller.get()
        val stale = SessionStore.active(app)!!
        ShadowLooper.idleMainLooper(1000, TimeUnit.MILLISECONDS)
        assertTrue(service.finish(false))
        SessionStore.active(app, stale)
        SessionStore.snapshot(app)
        val saved = SessionStore.all(app).single()
        assertFalse(saved.getBoolean("interrupted"))
        assertTrue(saved.getLong("durationMs") > stale.getLong("durationMs"))
        SessionStore.delete(app, service.sessionId)
        SessionStore.active(app, stale)
        SessionStore.snapshot(app)
        assertTrue(SessionStore.all(app).single().getBoolean("deleted"))
        assertNull(SessionStore.active(app))
        controller.destroy()
    }

    // Simulate a commit returning false after SharedPreferences changed in memory.
    @Implements(className = "android.app.SharedPreferencesImpl\$EditorImpl", isInAndroidSdk = false)
    class FailedWrite {
        @RealObject lateinit var editor: Any
        companion object { var failNext = false }
        @Implementation
        protected fun commit(): Boolean {
            val result = Shadow.directlyOn<Boolean>(editor, "android.app.SharedPreferencesImpl\$EditorImpl", "commit")
            if (!failNext) return result
            failNext = false
            return false
        }
    }

    @Test @Config(shadows = [FailedWrite::class])
    fun firstWriteFailureRejectsLaunchAndReleasesResources() {
        val command = intent()
        val replies = mutableListOf<String?>()
        ColdService.requestStart(app, command) { replies.add(it) }
        FailedWrite.failNext = true
        val controller = start(command)
        assertEquals("coldStorage", replies.single())
        assertNull(ColdService.instance)
        assertTrue(shadowOf(controller.get()).isForegroundStopped)
        assertNull(SessionStore.active(app))
        assertTrue(SessionStore.all(app).isEmpty())
        controller.destroy()
    }

    @Test @Config(shadows = [FailedWrite::class])
    fun failedFinalSaveRestoresTheLastCheckpointAndSurfacesFailure() {
        val controller = start()
        val service = controller.get()
        ShadowLooper.idleMainLooper(6100, TimeUnit.MILLISECONDS)
        val last = SessionStore.active(app)!!.getLong("durationMs")
        assertEquals(5000L, last)
        FailedWrite.failNext = true
        assertFalse(service.finish(false))
        assertNull(ColdService.instance)
        assertTrue(shadowOf(service).isForegroundStopped)
        assertTrue(SessionStore.all(app).isEmpty())
        assertEquals(last, SessionStore.active(app)?.getLong("durationMs"))
        val snapshot = SessionStore.snapshot(app)
        assertEquals("coldStorage", snapshot.getJSONObject("coldError").getString("code"))
        assertEquals(service.sessionId, snapshot.getJSONObject("coldError").getString("id"))
        val saved = SessionStore.all(app).single()
        assertTrue(saved.getBoolean("interrupted"))
        assertEquals(last, saved.getLong("durationMs"))
        assertNull(SessionStore.active(app))
        controller.destroy()
    }

    @Test @Config(shadows = [FailedWrite::class])
    fun failedPeriodicCheckpointStopsCleanlyAndPreservesPreviousProgress() {
        val controller = start()
        ShadowLooper.idleMainLooper(5100, TimeUnit.MILLISECONDS)
        FailedWrite.failNext = true
        ShadowLooper.idleMainLooper(5000, TimeUnit.MILLISECONDS)
        assertNull(ColdService.instance)
        assertTrue(shadowOf(controller.get()).isForegroundStopped)
        assertEquals(5000L, SessionStore.active(app)?.getLong("durationMs"))
        FailedWrite.failNext = true
        val failed = SessionStore.snapshot(app)
        assertTrue(failed.isNull("active"))
        assertEquals("coldStorage", failed.getJSONObject("coldError").getString("code"))
        assertTrue(SessionStore.all(app).isEmpty())
        assertEquals(5000L, SessionStore.active(app)?.getLong("durationMs"))
        controller.destroy()
    }
}
