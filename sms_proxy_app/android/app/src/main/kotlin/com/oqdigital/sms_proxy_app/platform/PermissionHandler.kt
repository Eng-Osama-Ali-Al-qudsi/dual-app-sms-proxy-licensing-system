package com.oqdigital.sms_proxy_app.platform

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat

/**
 * Handles least-privilege runtime permissions (`SEND_SMS` and Android 13+ `POST_NOTIFICATIONS`).
 * Never requests `READ_SMS` or `RECEIVE_SMS`.
 */
class PermissionHandler(private val context: Context) {

    private var pendingCallback: ((Map<String, Boolean>) -> Unit)? = null

    fun currentStatus(): Map<String, Boolean> {
        val sendSmsGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.SEND_SMS,
        ) == PackageManager.PERMISSION_GRANTED

        val notificationsGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

        return mapOf(
            "send_sms" to sendSmsGranted,
            "post_notifications" to notificationsGranted,
        )
    }

    fun hasSendSmsPermission(): Boolean = currentStatus()["send_sms"] == true

    fun requestPermissions(
        activity: Activity?,
        callback: (Map<String, Boolean>) -> Unit,
    ) {
        val current = currentStatus()
        if (activity == null) {
            callback(current)
            return
        }

        val toRequest = mutableListOf<String>()
        if (current["send_sms"] != true) {
            toRequest.add(Manifest.permission.SEND_SMS)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            current["post_notifications"] != true
        ) {
            toRequest.add(Manifest.permission.POST_NOTIFICATIONS)
        }

        if (toRequest.isEmpty()) {
            callback(current)
            return
        }

        pendingCallback = callback
        ActivityCompat.requestPermissions(
            activity,
            toRequest.toTypedArray(),
            REQUEST_CODE_SMS_PERMISSIONS,
        )
    }

    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE_SMS_PERMISSIONS) {
            return false
        }
        val callback = pendingCallback
        pendingCallback = null
        callback?.invoke(currentStatus())
        return true
    }

    companion object {
        const val REQUEST_CODE_SMS_PERMISSIONS = 4201
    }
}
