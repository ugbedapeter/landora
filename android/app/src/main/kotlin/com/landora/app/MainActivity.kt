package com.landora.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannel()
    }

    // Push notifications arrive on this channel, so the phone's settings
    // show "Landora updates" instead of "Miscellaneous". The id must match
    // ANDROID_CHANNEL in supabase/functions/push/index.ts and the default
    // channel in AndroidManifest.xml.
    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "landora_updates",
            "Landora updates",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Messages, inspections, listings and announcements"
        }
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }
}
