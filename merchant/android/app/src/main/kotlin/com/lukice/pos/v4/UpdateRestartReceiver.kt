package com.lukice.pos.v4

import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper

/**
 * Self-update kills the running process. After Package Installer finishes, V1
 * (API 22) returns to the launcher. [ACTION_MY_PACKAGE_REPLACED] runs in the
 * new package; a short-lived service relaunches [MainActivity] after the
 * installer UI has gone.
 */
class UpdateRestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) {
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            context.startService(Intent(context, UpdateRestartService::class.java))
            return
        }
        UpdateRestartService.launchApp(context)
    }
}

class UpdateRestartService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Handler(Looper.getMainLooper()).postDelayed({
            launchApp(this)
            stopSelf()
        }, 1_500)
        return START_NOT_STICKY
    }

    companion object {
        fun launchApp(context: Context) {
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: return
            launch.addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED,
            )
            context.startActivity(launch)
        }
    }
}
