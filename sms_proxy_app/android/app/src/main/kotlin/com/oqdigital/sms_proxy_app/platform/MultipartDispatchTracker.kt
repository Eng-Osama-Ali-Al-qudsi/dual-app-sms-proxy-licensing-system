package com.oqdigital.sms_proxy_app.platform

import com.oqdigital.sms_proxy_app.models.DispatchLedgerStates
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes

/**
 * Pure Kotlin state reducer for single-part and multipart SMS `sentIntent` callbacks.
 *
 * Guarantees:
 * - Status becomes [DispatchLedgerStates.SENT_OK] ONLY when ALL parts return OK.
 * - Partial failure (some parts OK, some parts FAILED) in ANY callback order becomes
 *   [DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY] (`dispatch_ambiguous_no_auto_retry`),
 *   so the message is NEVER automatically re-sent.
 * - Confirmed failure ([DispatchLedgerStates.SEND_FAILED_CONFIRMED]) is reported ONLY
 *   when ALL parts report failure and ZERO parts succeeded.
 * - Duplicate callbacks for an already-reported part index are ignored idempotently.
 */
object MultipartDispatchTracker {

    data class State(
        val totalParts: Int,
        val okParts: Int,
        val failedParts: Int,
        val reportedParts: Set<Int>,
        val state: String,
        val sentResultCode: Int? = null,
        val errorCode: String? = null,
    )

    fun applyPartResult(
        current: State,
        partIndex: Int,
        isOk: Boolean,
        resultCode: Int,
        errorCode: String?,
    ): State {
        val total = current.totalParts.coerceAtLeast(1)
        if (partIndex in current.reportedParts) {
            return current
        }

        val nextReported = current.reportedParts + partIndex
        val nextOk = if (isOk) current.okParts + 1 else current.okParts
        val nextFailed = if (isOk) current.failedParts else current.failedParts + 1

        var nextResultCode = current.sentResultCode
        var nextErrorCode = current.errorCode

        if (!isOk && nextErrorCode == null) {
            nextErrorCode = errorCode ?: SmsErrorCodes.SEND_FAILED_GENERIC
            nextResultCode = resultCode
        }

        val nextState: String
        if (nextFailed > 0 && (nextOk + nextFailed >= total || total == 1)) {
            if (nextOk > 0) {
                nextState = DispatchLedgerStates.AMBIGUOUS_NO_AUTO_RETRY
                nextErrorCode = SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY
            } else {
                nextState = DispatchLedgerStates.SEND_FAILED_CONFIRMED
            }
        } else if (nextOk >= total) {
            nextState = DispatchLedgerStates.SENT_OK
            nextResultCode = resultCode
            nextErrorCode = null
        } else {
            nextState = current.state
        }

        return State(
            totalParts = total,
            okParts = nextOk,
            failedParts = nextFailed,
            reportedParts = nextReported,
            state = nextState,
            sentResultCode = nextResultCode,
            errorCode = nextErrorCode,
        )
    }
}
