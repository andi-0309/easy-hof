package io.github.andi_0309.easyhof

import android.content.Context
import androidx.health.services.client.HealthServices
import androidx.health.services.client.ExerciseUpdateCallback
import androidx.health.services.client.data.*
import com.google.common.util.concurrent.ListenableFuture

// ExerciseInfo exposes an Int. In Health Services 1.1.0 its companion
// constants are library-restricted. Keep the mapping at the API boundary.
// https://developer.android.com/reference/kotlin/androidx/health/services/client/data/ExerciseInfo
internal enum class ExerciseOwner {
    OTHER, EASY_HOF, NONE, UNKNOWN;

    companion object {
        fun fromStatus(value: Int): ExerciseOwner = when (value) {
            1 -> OTHER
            2 -> EASY_HOF
            3 -> NONE
            else -> UNKNOWN
        }
    }
}

/** Health Services owns sensor configuration; we never supersede another app's workout. */
class PlatformHeartRateSource(
    context: Context,
    private val sample: (Int, Long) -> Unit,
    private val status: (String) -> Unit,
) : HeartRateSource {
    private val client = HealthServices.getClient(context).exerciseClient
    private val executor = context.mainExecutor
    private var closed = false
    private var owned = false
    private var registered = false
    private var resuming = false
    private var lastSample = -1L
    private var config: ExerciseConfig? = null
    private fun <T> after(future: ListenableFuture<T>, block: (T) -> Unit) {
        future.addListener({
            try { if (!closed) block(future.get()) } catch (_: Exception) { if (!closed) status("unavailable") }
        }, executor)
    }
    private val callback = object : ExerciseUpdateCallback {
        override fun onRegistered() {
            if (closed) { client.clearUpdateCallbackAsync(this); return }
            registered = true
            if (resuming) { status("waiting"); return }
            val future = client.startExerciseAsync(config ?: return)
            future.addListener({
                try {
                    future.get()
                    if (closed) client.endExerciseAsync() else { owned = true; status("waiting") }
                } catch (_: Exception) { if (!closed) status("unavailable") }
            }, executor)
        }
        override fun onRegistrationFailed(throwable: Throwable) { if (!closed) status("unavailable") }
        override fun onExerciseUpdateReceived(update: ExerciseUpdate) {
            if (closed) return
            if (update.exerciseStateInfo.state.isEnded) { owned = false; status("unavailable"); return }
            for (point in update.latestMetrics.getData(DataType.HEART_RATE_BPM).sortedBy { it.timeDurationFromBoot }) {
                val time = point.timeDurationFromBoot.toMillis()
                val value = point.value
                if (!value.isFinite() || value !in 25.0..240.0 || time <= lastSample) continue
                lastSample = time
                sample(value.toInt(), time)
            }
        }
        override fun onLapSummaryReceived(lapSummary: ExerciseLapSummary) { }
        override fun onAvailabilityChanged(dataType: DataType<*, *>, availability: Availability) {
            if (!closed && dataType == DataType.HEART_RATE_BPM && availability != DataTypeAvailability.AVAILABLE) status("waiting")
        }
    }
    override fun start() {
        status("waiting")
        try {
            after(client.getCurrentExerciseInfoAsync()) { info ->
                // Start a workout only if Health Services explicitly reports
                // that the slot is free. Never displace an unknown owner.
                resuming = when (ExerciseOwner.fromStatus(info.exerciseTrackedStatus)) {
                    ExerciseOwner.OTHER -> { status("busy"); return@after }
                    ExerciseOwner.UNKNOWN -> { status("unavailable"); return@after }
                    ExerciseOwner.EASY_HOF -> true
                    ExerciseOwner.NONE -> false
                }
                owned = resuming
                after(client.getCapabilitiesAsync()) { capabilities ->
                    val type = ExerciseType.WORKOUT
                    if (type !in capabilities.supportedExerciseTypes || DataType.HEART_RATE_BPM !in capabilities.getExerciseTypeCapabilities(type).supportedDataTypes) {
                        status("unavailable"); return@after
                    }
                    config = ExerciseConfig(type, setOf(DataType.HEART_RATE_BPM), isAutoPauseAndResumeEnabled = false, isGpsEnabled = false)
                    client.setUpdateCallback(executor, callback)
                }
            }
        } catch (_: Exception) { status("unavailable") }
    }
    override fun stop() {
        if (closed) return
        closed = true
        try {
            if (owned) client.endExerciseAsync()
            if (registered) client.clearUpdateCallbackAsync(callback)
        } catch (_: Exception) { }
    }
}
