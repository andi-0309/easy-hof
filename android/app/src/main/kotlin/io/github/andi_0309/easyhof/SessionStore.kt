package io.github.andi_0309.easyhof

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.util.UUID

/** One durable record per session; tombstones survive reconnects. */
object SessionStore {
    // Both the engine and this cache disappear with the app process. Never
    // serialize an unchanged archive for each second of a live timer.
    private var revision = 0L
    private fun prefs(context: Context) = context.getSharedPreferences("easy_hof", Context.MODE_PRIVATE)
    @Synchronized fun all(context: Context): List<JSONObject> {
        val array = JSONArray(prefs(context).getString("sessions", "[]"))
        return (0 until array.length()).map { array.getJSONObject(it) }
    }
    fun valid(record: JSONObject): Boolean {
        if (record.opt("id") !is String || record.opt("updatedAt") !is Number) return false
        if (!record.optString("id").matches(Regex("[A-Za-z0-9-]{1,120}")) || record.optLong("updatedAt", -1) < 0) return false
        if (record.optBoolean("deleted")) return true
        if (record.optString("kind") !in listOf("breathing", "shower", "bath")) return false
        if (record.opt("durationMs") !is Number) return false
        for (field in listOf("hrCount", "hrSum", "hrMin", "hrMax")) {
            if (record.has(field) && record.opt(field) !is Number) return false
        }
        if (record.has("temperature") && !record.isNull("temperature") && record.opt("temperature") !is Number) return false
        if (record.optLong("durationMs", -1) !in 0..86400000L) return false
        try { Instant.parse(record.getString("startedAt")) } catch (_: Exception) { return false }
        if (record.has("temperature") && !record.isNull("temperature") && record.optDouble("temperature", Double.NaN) !in -2.0..40.0) return false
        if (!HeartRateTrace.valid(record)) return false
        if (record.has("retentions")) {
            val holds = record.optJSONArray("retentions") ?: return false
            if (holds.length() > 10 || (0 until holds.length()).any { holds.opt(it) !is Number || holds.optLong(it, -1) !in 0..86400000L }) return false
        }
        if (record.optInt("hrCount") > 0 && (!record.has("hrSum") || !record.has("hrMin") || !record.has("hrMax"))) return false
        return true
    }
    // SharedPreferences can update its in-memory map before a disk write fails.
    // Restore both keys on failure so a later snapshot cannot report a phantom save.
    // All writers of these two keys hold the SessionStore lock.
    private fun commitTraining(context: Context, editor: SharedPreferences.Editor) {
        val store = prefs(context)
        val sessions = store.getString("sessions", null)
        val checkpoint = store.getString("active", null)
        try {
            check(editor.commit()) { "Storage unavailable" }
        } catch (e: Exception) {
            runCatching { store.edit().putString("sessions", sessions).putString("active", checkpoint).commit() }
            throw e
        }
    }

    @Synchronized fun merge(context: Context, incoming: JSONObject, closeCold: Boolean = false): Boolean {
        if (!valid(incoming)) return false
        val records = all(context).toMutableList()
        val index = records.indexOfFirst { it.optString("id") == incoming.optString("id") }
        if (index >= 0) {
            val old = records[index]
            // A deleted record cannot be resurrected by an offline copy.
            if (old.optBoolean("deleted") && !incoming.optBoolean("deleted")) return false
            if (!incoming.optBoolean("deleted") && old.optLong("updatedAt") >= incoming.optLong("updatedAt")) return false
            if (old.toString() == incoming.toString()) return false
            records[index] = incoming
        } else records.add(incoming)
        val editor = prefs(context).edit().putString("sessions", JSONArray(records).toString())
        if (closeCold) {
            check(active(context)?.optString("id") == incoming.getString("id"))
            editor.remove("active")
        }
        commitTraining(context, editor)
        revision++
        // The pulse cache and Wear DataItem must survive a failed history write.
        if (incoming.optBoolean("deleted")) BreathingPulse.delete(context, incoming.getString("id"))
        HealthArchive.changed(context)
        return true
    }
    fun newSession(context: Context, record: JSONObject, closeCold: Boolean = false): JSONObject {
        record.put("id", record.optString("id").ifBlank { UUID.randomUUID().toString() })
        record.put("updatedAt", System.currentTimeMillis())
        record.put("source", if (context.packageManager.hasSystemFeature("android.hardware.type.watch")) "wear" else "phone")
        BreathingPulse.attach(context, record)
        require(valid(record)) { "Invalid session" }
        val stored = merge(context, record, closeCold)
        if (closeCold) check(stored) { "Session could not be finalized" }
        SessionSync.publish(context, record)
        return record
    }
    fun delete(context: Context, id: String) {
        val old = all(context).firstOrNull { it.optString("id") == id } ?: return
        val tombstone = JSONObject().put("id", id).put("deleted", true)
            .put("updatedAt", maxOf(System.currentTimeMillis(), old.optLong("updatedAt") + 1))
        merge(context, tombstone)
        SessionSync.publish(context, tombstone)
    }
    @Synchronized fun active(context: Context): JSONObject? = prefs(context).getString("active", null)?.let { JSONObject(it) }
    @Synchronized fun active(context: Context, record: JSONObject?) {
        commitTraining(context, prefs(context).edit().putString("active", record?.toString()))
    }
    /** Recover the last durable checkpoint without restarting or extending its clock. */
    @Synchronized fun recoverCold(context: Context): Boolean {
        if (ColdService.instance != null) return true
        var id: String? = null
        return try {
            val orphan = active(context) ?: return true
            id = orphan.getString("id")
            if (all(context).any { it.optString("id") == id }) {
                // Legacy versions could leave the checkpoint after the final save.
                active(context, null)
            } else {
                orphan.put("interrupted", true).remove("bpm")
                newSession(context, orphan, closeCold = true)
            }
            true
        } catch (_: Exception) {
            ColdService.storageFailed(id)
            false
        }
    }
    fun setting(context: Context, value: String? = null): String {
        if (value != null) check(prefs(context).edit().putString("settings", value).commit())
        return prefs(context).getString("settings", "") ?: ""
    }
    fun status(context: Context, value: String) { prefs(context).edit().putString("syncStatus", value).apply() }
    fun received(context: Context) { prefs(context).edit().putString("lastReceived", Instant.now().toString()).apply(); status(context, "received") }
    fun snapshot(context: Context, knownRevision: Long? = null): JSONObject {
        recoverCold(context)
        val result = synchronized(this) {
            val state = JSONObject().put("revision", revision)
            if (knownRevision != revision) {
                val sessions = all(context).filter { !it.optBoolean("deleted") }.sortedByDescending { it.optString("startedAt") }
                state.put("sessions", JSONArray(sessions))
            }
            state
        }
        return result
            .put("coldError", ColdService.storageErrorId?.let { JSONObject().put("id", it).put("code", "coldStorage") })
            .put("active", ColdService.instance?.snapshot() ?: BreathingPulse.remoteCold(context) ?: JSONObject.NULL)
            .put("phoneAppAvailable", if (prefs(context).contains("phoneAppAvailable")) prefs(context).getBoolean("phoneAppAvailable", false) else JSONObject.NULL)
            .put("companionSettings", setting(context).takeIf { it.isNotBlank() }?.let { JSONObject(it) } ?: JSONObject.NULL)
            .put("breathingRequest", BreathingPulse.request(context) ?: JSONObject.NULL)
            .put("watchPulse", BreathingPulseService.instance?.snapshot() ?: JSONObject.NULL)
            .put("breathingPulse", BreathingPulse.latest(context) ?: JSONObject.NULL)
            .put("healthConnect", HealthArchive.status(context))
            .put("syncStatus", prefs(context).getString("syncStatus", "ready"))
            .put("lastReceived", prefs(context).getString("lastReceived", null))
    }
}
