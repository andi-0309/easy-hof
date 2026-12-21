package io.github.andi_0309.easyhof

import android.content.Context
import android.hardware.input.InputManager
import android.view.InputDevice
import android.view.MotionEvent

object RotaryInput {
    /** A touch-only watch must not require a rotary encoder to unlock. */
    fun available(context: Context): Boolean = runCatching {
        val manager = context.getSystemService(InputManager::class.java)
        manager.inputDeviceIds.any { id ->
            manager.getInputDevice(id)?.supportsSource(InputDevice.SOURCE_ROTARY_ENCODER) == true
        }
    }.getOrDefault(false)

    fun delta(event: MotionEvent, scrollFactor: Float, density: Float): Double? {
        if (event.action != MotionEvent.ACTION_SCROLL || !event.isFromSource(InputDevice.SOURCE_ROTARY_ENCODER) || density <= 0f) return null
        val delta = -event.getAxisValue(MotionEvent.AXIS_SCROLL) * scrollFactor / density
        return if (delta.isFinite()) delta.toDouble() else null
    }
}
