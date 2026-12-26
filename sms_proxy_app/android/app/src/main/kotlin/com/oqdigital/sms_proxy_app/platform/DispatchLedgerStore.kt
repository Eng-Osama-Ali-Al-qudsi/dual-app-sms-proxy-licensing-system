package com.oqdigital.sms_proxy_app.platform

import android.content.Context
import android.content.SharedPreferences
import com.oqdigital.sms_proxy_app.models.DispatchLedgerStates
import com.oqdigital.sms_proxy_app.models.SmsDeliveryResult
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes
import org.json.JSONArray
import org.json.JSONObject

/**
 * Crash-safe local ledger backed by synchronous SharedPreferences (`commit()`).
 *
 * PRIVACY: Stores ONLY `request_id`, state, claim/result metadata, and UTC epoch ms.
 * NEVER stores `message_body` or recipient phone numbers.
 */
class DispatchLedgerStore(context: Context) {

    private val prefs: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFS_NAME,
        Context.MODE_PRIVATE,
    )

    @Synchronized
    fun recordDispatchStarted(
        requestId: String,
        claimToken: String,
        totalParts: Int,
        nowMs: Long = System.currentTimeMillis(),
    ): Boolean {
        val existing = getEntryJson(requestId)
        if (existing != null) {
            val state = existing.optString("state")
            if (state == DispatchLedgerStates.DISPATCH_STARTED ||
                state == DispatchLedgerStates.SENT_OK ||
                state == DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY
            ) {
                return false
            }
        }

        val entry = JSONObject()
            .put("request_id", requestId)
            .put("claim_token", claimToken)
            .put("state", DispatchLedgerStates.DISPATCH_STARTED)
            .put("total_parts", totalParts.coerceAtLeast(1))
            .put("ok_parts", 0)
            .put("failed_parts", 0)
            .put("reported_parts", JSONArray())
            .put("updated_at_ms", nowMs)
            .put("pending_sync", true)

        return saveEntrySync(requestId, entry)
    }

    @Synchronized
    fun recordPartSentResult(
        requestId: String,
        partIndex: Int,
        isOk: Boolean,
        resultCode: Int,
        errorCode: String?,
        nowMs: Long = System.currentTimeMillis(),
    ): SmsDeliveryResult? {
        val entry = getEntryJson(requestId) ?: return null
        val reportedJson = entry.optJSONArray("reported_parts") ?: JSONArray()
        val reportedSet = mutableSetOf<Int>()
        for (i in 0 until reportedJson.length()) {
            reportedSet.add(reportedJson.optInt(i))
        }

        val current = MultipartDispatchTracker.State(
            totalParts = entry.optInt("total_parts", 1),
            okParts = entry.optInt("ok_parts", 0),
            failedParts = entry.optInt("failed_parts", 0),
            reportedParts = reportedSet,
            state = entry.optString("state", DispatchLedgerStates.DISPATCH_STARTED),
            sentResultCode = if (entry.has("sent_result_code")) entry.optInt("sent_result_code") else null,
            errorCode = if (entry.has("error_code")) entry.optString("error_code") else null,
        )

        val next = MultipartDispatchTracker.applyPartResult(
            current = current,
            partIndex = partIndex,
            isOk = isOk,
            resultCode = resultCode,
            errorCode = errorCode,
        )
        if (next === current) {
            return entryToResult(entry)
        }

        val nextReportedJson = JSONArray()
        next.reportedParts.sorted().forEach { nextReportedJson.put(it) }

        entry.put("reported_parts", nextReportedJson)
        entry.put("ok_parts", next.okParts)
        entry.put("failed_parts", next.failedParts)
        entry.put("state", next.state)
        entry.put("updated_at_ms", nowMs)
        entry.put("pending_sync", true)

        if (next.sentResultCode != null) {
            entry.put("sent_result_code", next.sentResultCode)
        } else {
            entry.remove("sent_result_code")
        }
        if (next.errorCode != null) {
            entry.put("error_code", next.errorCode)
        } else {
            entry.remove("error_code")
        }

        saveEntrySync(requestId, entry)
        return entryToResult(entry)
    }

    @Synchronized
    fun markAmbiguous(
        requestId: String,
        nowMs: Long = System.currentTimeMillis(),
    ): SmsDeliveryResult? {
        val entry = getEntryJson(requestId) ?: return null
        if (entry.optString("state") == DispatchLedgerStates.SENT_OK ||
            entry.optString("state") == DispatchLedgerStates.SEND_FAILED_CONFIRMED
        ) {
            return entryToResult(entry)
        }
        entry.put("state", DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY)
        entry.put("error_code", SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY)
        entry.put("updated_at_ms", nowMs)
        entry.put("pending_sync", true)
        saveEntrySync(requestId, entry)
        return entryToResult(entry)
    }

    /**
     * Called on BOOT_COMPLETED or app startup reconciliation.
     * Any request stuck in DISPATCH_STARTED across a reboot or process death is marked
     * [DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY] and must NEVER be re-sent automatically.
     */
    @Synchronized
    fun markAllStartedAsAmbiguous(nowMs: Long = System.currentTimeMillis()): Int {
        val all = prefs.all
        var updated = 0
        for ((key, value) in all) {
            if (!key.startsWith(ENTRY_PREFIX) || value !is String) continue
            val json = try {
                JSONObject(value)
            } catch (_: Exception) {
                continue
            }
            if (json.optString("state") == DispatchLedgerStates.DISPATCH_STARTED) {
                json.put("state", DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY)
                json.put("error_code", SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY)
                json.put("updated_at_ms", nowMs)
                json.put("pending_sync", true)
                if (prefs.edit().putString(key, json.toString()).commit()) {
                    updated += 1
                }
            }
        }
        return updated
    }

    @Synchronized
    fun acknowledgeSynced(requestId: String): Boolean {
        val entry = getEntryJson(requestId) ?: return false
        entry.put("pending_sync", false)
        return saveEntrySync(requestId, entry)
    }

    @Synchronized
    fun getEntry(requestId: String): SmsDeliveryResult? {
        return getEntryJson(requestId)?.let(::entryToResult)
    }

    @Synchronized
    fun getPendingSyncResults(): List<SmsDeliveryResult> {
        val results = mutableListOf<SmsDeliveryResult>()
        for ((key, value) in prefs.all) {
            if (!key.startsWith(ENTRY_PREFIX) || value !is String) continue
            val json = try {
                JSONObject(value)
            } catch (_: Exception) {
                continue
            }
            if (json.optBoolean("pending_sync", false)) {
                results.add(entryToResult(json))
            }
        }
        return results.sortedBy { it.updatedAtMs }
    }

    @Synchronized
    fun getAllEntries(): List<SmsDeliveryResult> {
        val results = mutableListOf<SmsDeliveryResult>()
        for ((key, value) in prefs.all) {
            if (!key.startsWith(ENTRY_PREFIX) || value !is String) continue
            val json = try {
                JSONObject(value)
            } catch (_: Exception) {
                continue
            }
            results.add(entryToResult(json))
        }
        return results.sortedByDescending { it.updatedAtMs }
    }

    @Synchronized
    fun canAttemptSend(requestId: String): Boolean {
        val entry = getEntryJson(requestId) ?: return true
        return entry.optString("state") == DispatchLedgerStates.SEND_FAILED_CONFIRMED
    }

    private fun getEntryJson(requestId: String): JSONObject? {
        val raw = prefs.getString("$ENTRY_PREFIX$requestId", null) ?: return null
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            null
        }
    }

    private fun saveEntrySync(requestId: String, entry: JSONObject): Boolean {
        return prefs.edit()
            .putString("$ENTRY_PREFIX$requestId", entry.toString())
            .commit()
    }

    private fun entryToResult(json: JSONObject): SmsDeliveryResult {
        return SmsDeliveryResult(
            requestId = json.optString("request_id"),
            state = json.optString("state"),
            resultCode = if (json.has("sent_result_code")) json.optInt("sent_result_code") else null,
            errorCode = if (json.has("error_code")) json.optString("error_code") else null,
            updatedAtMs = json.optLong("updated_at_ms", 0L),
            pendingSync = json.optBoolean("pending_sync", false),
        )
    }

    companion object {
        private const val PREFS_NAME = "sms_proxy_dispatch_ledger"
        private const val ENTRY_PREFIX = "req_"
    }
}
