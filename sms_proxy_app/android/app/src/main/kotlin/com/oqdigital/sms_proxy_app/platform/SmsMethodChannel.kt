package com.oqdigital.sms_proxy_app.platform

import android.app.Activity
import android.content.Context
import android.os.Handler
import android.os.Looper
import com.oqdigital.sms_proxy_app.models.SmsDeliveryResult
import com.oqdigital.sms_proxy_app.models.SmsErrorCodes
import com.oqdigital.sms_proxy_app.services.SmsProcessingService
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Exact MethodChannel bridge: `com.sms_proxy/sms`.
 */
class SmsMethodChannel(
    private val context: Context,
    private val activityProvider: () -> Activity?,
    messenger: BinaryMessenger,
    val permissionHandler: PermissionHandler,
) : MethodChannel.MethodCallHandler {

    private val ledgerStore = DispatchLedgerStore(context)
    private val smsHandler = SmsManagerHandler(context, permissionHandler, ledgerStore)
    private val channel = MethodChannel(messenger, CHANNEL_NAME)

    init {
        channel.setMethodCallHandler(this)
        activeInstance = this
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getPermissionStatus" -> {
                result.success(permissionHandler.currentStatus())
            }

            "requestPermissions" -> {
                permissionHandler.requestPermissions(activityProvider()) { status ->
                    result.success(status)
                }
            }

            "getSimState" -> {
                result.success(smsHandler.getSimState())
            }

            "isNetworkConnected" -> {
                result.success(smsHandler.isNetworkConnected())
            }

            "startGatewayService" -> {
                if (!permissionHandler.hasSendSmsPermission()) {
                    result.error(
                        SmsErrorCodes.PERMISSION_DENIED,
                        "SEND_SMS permission is required before starting gateway service.",
                        null,
                    )
                    return
                }
                try {
                    SmsProcessingService.start(context)
                    result.success(true)
                } catch (ex: Exception) {
                    result.error(
                        SmsErrorCodes.SERVICE_ERROR,
                        ex.javaClass.simpleName,
                        null,
                    )
                }
            }

            "stopGatewayService" -> {
                try {
                    SmsProcessingService.stop(context)
                    result.success(true)
                } catch (ex: Exception) {
                    result.error(
                        SmsErrorCodes.SERVICE_ERROR,
                        ex.javaClass.simpleName,
                        null,
                    )
                }
            }

            "isGatewayServiceRunning" -> {
                result.success(SmsProcessingService.isRunning)
            }

            "sendSms" -> {
                val requestId = call.argument<String>("request_id").orEmpty()
                val claimToken = call.argument<String>("claim_token").orEmpty()
                val destinationPhone = call.argument<String>("destination_phone").orEmpty()
                val messageBody = call.argument<String>("message_body").orEmpty()

                when (val outcome = smsHandler.sendSms(requestId, claimToken, destinationPhone, messageBody)) {
                    is SmsManagerHandler.SendHandoffOutcome.AcceptedByRadio -> {
                        result.success(
                            mapOf(
                                "accepted" to true,
                                "request_id" to requestId,
                                "total_parts" to outcome.totalParts,
                            ),
                        )
                    }

                    is SmsManagerHandler.SendHandoffOutcome.Rejected -> {
                        result.error(outcome.code, outcome.message, null)
                    }
                }
            }

            "getPendingDispatchResults" -> {
                result.success(ledgerStore.getPendingSyncResults().map { it.toMap() })
            }

            "getAllDispatchEntries" -> {
                result.success(ledgerStore.getAllEntries().map { it.toMap() })
            }

            "reconcileInterruptedDispatches" -> {
                val count = ledgerStore.markAllStartedAsAmbiguous()
                result.success(count)
            }

            "acknowledgeSyncedResult" -> {
                val requestId = call.argument<String>("request_id").orEmpty()
                if (requestId.isBlank()) {
                    result.error(SmsErrorCodes.INVALID_ARGUMENTS, "request_id is required.", null)
                } else {
                    result.success(ledgerStore.acknowledgeSynced(requestId))
                }
            }

            else -> result.notImplemented()
        }
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        if (activeInstance === this) {
            activeInstance = null
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.sms_proxy/sms"

        @Volatile
        private var activeInstance: SmsMethodChannel? = null
        private val mainHandler = Handler(Looper.getMainLooper())

        fun emitDispatchResult(deliveryResult: SmsDeliveryResult) {
            val instance = activeInstance ?: return
            mainHandler.post {
                instance.channel.invokeMethod("onDispatchResult", deliveryResult.toMap())
            }
        }
    }
}
