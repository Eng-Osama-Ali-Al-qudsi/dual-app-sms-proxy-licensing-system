package com.oqdigital.sms_proxy_app.receivers

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.SmsManager
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes
import com.oqdigital.sms_proxy_app.platform.DispatchLedgerStore
import com.oqdigital.sms_proxy_app.platform.SmsMethodChannel

/**
 * Receives Android `sentIntent` callbacks from [SmsManager].
 *
 * IMPORTANT: `Activity.RESULT_OK` confirms the radio accepted the SMS for sending;
 * it is NOT proof of delivery to the recipient device.
 */
class SmsDeliveryReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_SMS_SENT) return
        val requestId = intent.getStringExtra(EXTRA_REQUEST_ID) ?: return
        val partIndex = intent.getIntExtra(EXTRA_PART_INDEX, 0)
        val isOk = resultCode == Activity.RESULT_OK
        val errorCode = if (isOk) null else mapSmsErrorCode(resultCode)

        val store = DispatchLedgerStore(context)
        val updated = store.recordPartSentResult(
            requestId = requestId,
            partIndex = partIndex,
            isOk = isOk,
            resultCode = resultCode,
            errorCode = errorCode,
        ) ?: return

        SmsMethodChannel.emitDispatchResult(updated)
    }

    private fun mapSmsErrorCode(code: Int): String = when (code) {
        SmsManager.RESULT_ERROR_NO_SERVICE -> SmsErrorCodes.SEND_FAILED_NO_SERVICE
        SmsManager.RESULT_ERROR_NULL_PDU -> SmsErrorCodes.SEND_FAILED_NULL_PDU
        SmsManager.RESULT_ERROR_RADIO_OFF -> SmsErrorCodes.SEND_FAILED_RADIO_OFF
        SmsManager.RESULT_ERROR_LIMIT_EXCEEDED -> SmsErrorCodes.SEND_FAILED_LIMIT_EXCEEDED
        SmsManager.RESULT_ERROR_SHORT_CODE_NOT_ALLOWED -> SmsErrorCodes.SEND_FAILED_SHORT_CODE_NOT_ALLOWED
        else -> SmsErrorCodes.SEND_FAILED_GENERIC
    }

    companion object {
        const val ACTION_SMS_SENT = "com.oqdigital.sms_proxy_app.ACTION_SMS_SENT"
        const val EXTRA_REQUEST_ID = "request_id"
        const val EXTRA_PART_INDEX = "part_index"
        const val EXTRA_TOTAL_PARTS = "total_parts"
    }
}
