package com.remora.remora

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val SETTINGS_CHANNEL = "com.remora/settings"
        private const val NOTIFICATION_CHANNEL = "com.remora/connection_notification"
        private const val REQUEST_POST_NOTIFICATIONS = 4102
    }

    private var notificationMethodChannel: MethodChannel? = null
    private var pendingDeviceName: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SETTINGS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == "openAppSettings") {
                val intent = Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", packageName, null),
                )
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }

        val notifChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            NOTIFICATION_CHANNEL,
        )
        notificationMethodChannel = notifChannel

        RemoteNotificationReceiver.onAction = { action ->
            runOnUiThread {
                notificationMethodChannel?.invokeMethod("onAction", action)
            }
        }

        notifChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "showConnectedNotification" -> {
                    val deviceName = call.argument<String>("deviceName") ?: "TV"
                    showConnectedNotification(deviceName)
                    result.success(true)
                }
                "dismissConnectedNotification" -> {
                    dismissConnectedNotification()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val deviceName = pendingDeviceName
            pendingDeviceName = null
            if (deviceName != null) {
                startConnectionService(deviceName)
            }
        }
    }

    override fun onDestroy() {
        RemoteNotificationReceiver.onAction = null
        dismissConnectedNotification()
        super.onDestroy()
    }

    private fun showConnectedNotification(deviceName: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                pendingDeviceName = deviceName
                requestPermissions(
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQUEST_POST_NOTIFICATIONS,
                )
                return
            }
        }
        startConnectionService(deviceName)
    }

    private fun startConnectionService(deviceName: String) {
        val intent = Intent(this, RemoteConnectionService::class.java).apply {
            action = RemoteConnectionService.ACTION_START
            putExtra(RemoteConnectionService.EXTRA_DEVICE_NAME, deviceName)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun dismissConnectedNotification() {
        pendingDeviceName = null
        stopService(Intent(this, RemoteConnectionService::class.java))
    }
}
