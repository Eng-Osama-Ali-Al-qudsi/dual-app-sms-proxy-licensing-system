package com.oqdigital.sms_proxy_app

import com.oqdigital.sms_proxy_app.platform.PermissionHandler
import com.oqdigital.sms_proxy_app.platform.SmsMethodChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    private var smsMethodChannel: SmsMethodChannel? = null
    private var permissionHandler: PermissionHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val handler = PermissionHandler(applicationContext)
        permissionHandler = handler
        smsMethodChannel = SmsMethodChannel(
            context = applicationContext,
            activityProvider = { this },
            messenger = flutterEngine.dartExecutor.binaryMessenger,
            permissionHandler = handler,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        val handled = permissionHandler?.onRequestPermissionsResult(requestCode) == true
        if (!handled) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    override fun onDestroy() {
        smsMethodChannel?.dispose()
        smsMethodChannel = null
        super.onDestroy()
    }
}
