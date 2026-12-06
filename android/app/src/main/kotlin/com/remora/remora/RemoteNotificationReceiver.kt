package com.remora.remora

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class RemoteNotificationReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_VOLUME_DOWN = "com.remora.ACTION_VOLUME_DOWN"
        const val ACTION_VOLUME_UP = "com.remora.ACTION_VOLUME_UP"
        const val ACTION_DISCONNECT = "com.remora.ACTION_DISCONNECT"

        @Volatile
        var onAction: ((String) -> Unit)? = null
    }

    override fun onReceive(context: Context?, intent: Intent?) {
        val action = when (intent?.action) {
            ACTION_VOLUME_DOWN -> "volume_down"
            ACTION_VOLUME_UP -> "volume_up"
            ACTION_DISCONNECT -> "disconnect"
            else -> return
        }
        onAction?.invoke(action)
    }
}
