package com.remora.remora

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val SETTINGS_CHANNEL = "com.remora/settings"
        private const val NOTIFICATION_CHANNEL = "com.remora/connection_notification"
        private const val ANDROID_CHANNEL_ID = "remora_remote_connection"
        private const val NOTIFICATION_ID = 4101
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
            if (deviceName != null &&
                grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            ) {
                postConnectedNotification(deviceName)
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
        postConnectedNotification(deviceName)
    }

    private fun postConnectedNotification(deviceName: String) {
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                ANDROID_CHANNEL_ID,
                "Connected TV",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Quick volume and disconnect controls while connected"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            100,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, ANDROID_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Connected to $deviceName")
            .setContentText("Remote controls active")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(contentIntent)
            .addAction(
                buildAction(
                    RemoteNotificationReceiver.ACTION_VOLUME_DOWN,
                    101,
                    "Vol -",
                ),
            )
            .addAction(
                buildAction(
                    RemoteNotificationReceiver.ACTION_VOLUME_UP,
                    102,
                    "Vol +",
                ),
            )
            .addAction(
                buildAction(
                    RemoteNotificationReceiver.ACTION_DISCONNECT,
                    103,
                    "Disconnect",
                ),
            )

        manager.notify(NOTIFICATION_ID, builder.build())
    }

    private fun buildAction(
        actionName: String,
        requestCode: Int,
        label: String,
    ): Notification.Action {
        val intent = Intent(this, RemoteNotificationReceiver::class.java).apply {
            action = actionName
        }
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Action.Builder(null, label, pendingIntent).build()
    }

    private fun dismissConnectedNotification() {
        pendingDeviceName = null
        val manager =
            getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
    }
}
