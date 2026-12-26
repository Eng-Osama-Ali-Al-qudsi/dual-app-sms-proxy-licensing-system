package com.oqdigital.sms_proxy_app.receivers

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.oqdigital.sms_proxy_app.platform.DispatchLedgerStore

/**
 * Handles device reboot recovery safely:
 * - Marks any in-flight `DISPATCH_STARTED` entries as `AMBIGUOUS_NO_AUTO_RETRY` so they are
 *   NEVER automatically re-sent after a reboot.
 * - Does NOT silently start sending SMS in the background.
 */
class BootCompletedReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return
        val store = DispatchLedgerStore(context)
        store.markAllStartedAsAmbiguous()
    }
}
