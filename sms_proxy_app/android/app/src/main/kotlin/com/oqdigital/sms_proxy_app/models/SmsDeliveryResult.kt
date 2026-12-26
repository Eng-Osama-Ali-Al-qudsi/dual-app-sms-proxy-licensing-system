package com.oqdigital.sms_proxy_app.models

/**
 * Structured, PII-free SMS dispatch result returned across MethodChannel("com.sms_proxy/sms").
 *
 * NOTE: [SENT_OK] strictly reflects Android `sentIntent` returning `Activity.RESULT_OK`
 * (radio accepted the message). It does NOT prove delivery to the recipient handset.
 */
object SmsErrorCodes {
    const val INVALID_ARGUMENTS = "invalid_arguments"
    const val PERMISSION_DENIED = "permission_denied"
    const val NO_SIM = "no_sim"
    const val SIM_NOT_READY = "sim_not_ready"
    const val OFFLINE = "offline"
    const val DUPLICATE_REQUEST = "duplicate_request"
    const val DISPATCH_AMBIGUOUS_NO_AUTO_RETRY = "dispatch_ambiguous_no_auto_retry"
    const val SEND_FAILED_GENERIC = "send_failed_generic"
    const val SEND_FAILED_NO_SERVICE = "send_failed_no_service"
    const val SEND_FAILED_NULL_PDU = "send_failed_null_pdu"
    const val SEND_FAILED_RADIO_OFF = "send_failed_radio_off"
    const val SEND_FAILED_LIMIT_EXCEEDED = "send_failed_limit_exceeded"
    const val SEND_FAILED_SHORT_CODE_NOT_ALLOWED = "send_failed_short_code_not_allowed"
    const val LEDGER_PERSIST_FAILED = "ledger_persist_failed"
    const val SERVICE_ERROR = "service_error"
}

object DispatchLedgerStates {
    const val DISPATCH_STARTED = "dispatch_started"
    const val SENT_OK = "sent_ok"
    const val SEND_FAILED_CONFIRMED = "send_failed_confirmed"
    const val AMBIGUOUS_NO_AUTO_RETRY = "ambiguous_no_auto_retry"
}

data class SmsDeliveryResult(
    val requestId: String,
    val state: String,
    val resultCode: Int? = null,
    val errorCode: String? = null,
    val updatedAtMs: Long,
    val pendingSync: Boolean = true,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "request_id" to requestId,
        "state" to state,
        "sent_result_code" to resultCode,
        "error_code" to errorCode,
        "updated_at_ms" to updatedAtMs,
        "pending_sync" to pendingSync,
    )
}
