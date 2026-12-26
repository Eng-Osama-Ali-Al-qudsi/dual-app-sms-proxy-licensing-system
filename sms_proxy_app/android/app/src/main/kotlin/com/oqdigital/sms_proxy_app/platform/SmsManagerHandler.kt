package com.oqdigital.sms_proxy_app.platform

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.telephony.SmsManager
import android.telephony.TelephonyManager
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes
import com.oqdigital.sms_proxy_app.receivers.SmsDeliveryReceiver
import kotlin.math.abs

/**
 * Validated, privacy-safe native SMS dispatch handler using Android [SmsManager].
 *
 * Guarantees:
 * - Never sends without runtime `SEND_SMS` permission.
 * - Checks SIM state and network state cleanly (no `READ_PHONE_STATE` required).
 * - Synchronously commits `request_id` to [DispatchLedgerStore] BEFORE invoking `SmsManager`.
 * - Attaches explicit `sentIntent` [PendingIntent] targeting [SmsDeliveryReceiver].
 * - Never logs SMS body or full destination phone numbers.
 */
class SmsManagerHandler(
    private val context: Context,
    private val permissionHandler: PermissionHandler,
    private val ledgerStore: DispatchLedgerStore,
) {

    fun getSimState(): String {
        val tm = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return SIM_UNKNOWN
        return when (tm.simState) {
            TelephonyManager.SIM_STATE_READY -> SIM_READY
            TelephonyManager.SIM_STATE_ABSENT -> SIM_ABSENT
            TelephonyManager.SIM_STATE_PIN_REQUIRED,
            TelephonyManager.SIM_STATE_PUK_REQUIRED,
            TelephonyManager.SIM_STATE_NETWORK_LOCKED,
            -> SIM_LOCKED
            else -> SIM_NOT_READY
        }
    }

    fun isNetworkConnected(): Boolean {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            ?: return false
        val network = cm.activeNetwork ?: return false
        val caps = cm.getNetworkCapabilities(network) ?: return false
        return caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
    }

    fun sendSms(
        requestId: String,
        claimToken: String,
        destinationPhone: String,
        messageBody: String,
    ): SendHandoffOutcome {
        if (!SAFE_ID_REGEX.matches(requestId) || !SAFE_CLAIM_REGEX.matches(claimToken)) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.INVALID_ARGUMENTS,
                "Invalid request or claim identifier.",
            )
        }
        if (!E164_REGEX.matches(destinationPhone)) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.INVALID_ARGUMENTS,
                "Destination phone must follow international E.164 format.",
            )
        }
        if (messageBody.isBlank() || messageBody.length > MAX_MESSAGE_LENGTH) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.INVALID_ARGUMENTS,
                "Message body length is out of allowed bounds.",
            )
        }
        if (!permissionHandler.hasSendSmsPermission()) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.PERMISSION_DENIED,
                "SEND_SMS permission is not granted.",
            )
        }
        val simState = getSimState()
        if (simState == SIM_ABSENT) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.NO_SIM,
                "No SIM card detected on device.",
            )
        }
        if (simState != SIM_READY) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.SIM_NOT_READY,
                "SIM card is not ready ($simState).",
            )
        }
        if (!ledgerStore.canAttemptSend(requestId)) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.DUPLICATE_REQUEST,
                "Request already dispatched or ambiguous; automatic resend is blocked.",
            )
        }

        val smsManager = resolveSmsManager()
            ?: return SendHandoffOutcome.Rejected(
                SmsErrorCodes.SEND_FAILED_NO_SERVICE,
                "SmsManager service is unavailable on this device.",
            )

        val parts = smsManager.divideMessage(messageBody)
        if (parts.isEmpty()) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.INVALID_ARGUMENTS,
                "Message could not be segmented for dispatch.",
            )
        }

        // Persist synchronously BEFORE calling SmsManager to prevent duplicate sends across crashes.
        val persisted = ledgerStore.recordDispatchStarted(
            requestId = requestId,
            claimToken = claimToken,
            totalParts = parts.size,
        )
        if (!persisted) {
            return SendHandoffOutcome.Rejected(
                SmsErrorCodes.LEDGER_PERSIST_FAILED,
                "Could not persist dispatch ledger entry before SMS handoff.",
            )
        }

        return try {
            if (parts.size == 1) {
                val sentIntent = createSentPendingIntent(requestId = requestId, partIndex = 0, totalParts = 1)
                smsManager.sendTextMessage(destinationPhone, null, messageBody, sentIntent, null)
            } else {
                val sentIntents = ArrayList<PendingIntent>(parts.size)
                for (index in parts.indices) {
                    sentIntents.add(
                        createSentPendingIntent(
                            requestId = requestId,
                            partIndex = index,
                            totalParts = parts.size,
                        ),
                    )
                }
                smsManager.sendMultipartTextMessage(
                    destinationPhone,
                    null,
                    ArrayList(parts),
                    sentIntents,
                    null,
                )
            }
            SendHandoffOutcome.AcceptedByRadio(totalParts = parts.size)
        } catch (ex: SecurityException) {
            // Permission was revoked right before handoff; nothing was handed off.
            ledgerStore.recordPartSentResult(
                requestId = requestId,
                partIndex = 0,
                isOk = false,
                resultCode = -999,
                errorCode = SmsErrorCodes.PERMISSION_DENIED,
            )
            SendHandoffOutcome.Rejected(
                SmsErrorCodes.PERMISSION_DENIED,
                "SEND_SMS permission denied during dispatch.",
            )
        } catch (_: Exception) {
            // Outcome after invoking SmsManager is ambiguous -> never auto-retry!
            ledgerStore.markAmbiguous(requestId)
            SendHandoffOutcome.Rejected(
                SmsErrorCodes.DISPATCH_AMBIGUOUS_NO_AUTO_RETRY,
                "Unexpected error during SMS handoff; marked ambiguous to prevent duplicate send.",
            )
        }
    }

    private fun resolveSmsManager(): SmsManager? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            context.getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }
    }

    private fun createSentPendingIntent(
        requestId: String,
        partIndex: Int,
        totalParts: Int,
    ): PendingIntent {
        val intent = Intent(context, SmsDeliveryReceiver::class.java).apply {
            action = SmsDeliveryReceiver.ACTION_SMS_SENT
            setPackage(context.packageName)
            putExtra(SmsDeliveryReceiver.EXTRA_REQUEST_ID, requestId)
            putExtra(SmsDeliveryReceiver.EXTRA_PART_INDEX, partIndex)
            putExtra(SmsDeliveryReceiver.EXTRA_TOTAL_PARTS, totalParts)
        }
        val piRequestCode = abs("$requestId:$partIndex".hashCode())
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, piRequestCode, intent, flags)
    }

    sealed class SendHandoffOutcome {
        data class AcceptedByRadio(val totalParts: Int) : SendHandoffOutcome()
        data class Rejected(val code: String, val message: String) : SendHandoffOutcome()
    }

    companion object {
        const val SIM_READY = "ready"
        const val SIM_ABSENT = "absent"
        const val SIM_LOCKED = "locked"
        const val SIM_NOT_READY = "not_ready"
        const val SIM_UNKNOWN = "unknown"

        private const val MAX_MESSAGE_LENGTH = 1000
        private val SAFE_ID_REGEX = Regex("^[A-Za-z0-9_-]{8,128}$")
        private val SAFE_CLAIM_REGEX = Regex("^[A-Za-z0-9_-]{8,128}$")
        private val E164_REGEX = Regex("^\\+[1-9][0-9]{6,14}$")
    }
}
