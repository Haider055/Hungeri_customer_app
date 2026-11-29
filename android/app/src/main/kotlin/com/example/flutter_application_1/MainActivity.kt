package com.example.flutter_application_1

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createOrdersChannel()
    }

    /** Order pushes arrive high priority on channel "orders". */
    private fun createOrdersChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            "orders",
            "Order updates",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Updates about the orders you place"
        }
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }
}
