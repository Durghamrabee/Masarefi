
package com.durghamrabee.masarefi

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar
import java.util.TimeZone
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Locale

class ReminderReceiver : BroadcastReceiver() {
    companion object {
        private const val CHANNEL = "masarefi_daily"
        private const val ACTION = "com.durghamrabee.masarefi.DAILY"
        private fun preferences(c: Context) = c.getSharedPreferences("masarefi_security", Context.MODE_PRIVATE)
        private fun alarmIntent(c: Context) = PendingIntent.getBroadcast(c, 201,
            Intent(c, ReminderReceiver::class.java).setAction(ACTION),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        fun updateSchedule(c:Context,raw:String){
            require(raw.length<=1000000)
            JSONArray(raw)
            preferences(c).edit().putString("schedule",DeviceSecrets.seal(raw)).apply()
        }
        fun setEnabled(c: Context, enabled: Boolean) {
            preferences(c).edit().putBoolean("daily", enabled).apply()
            val alarm = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = alarmIntent(c)
            alarm.cancel(intent)
            if (!enabled) return
            val next = Calendar.getInstance(TimeZone.getTimeZone("Asia/Baghdad")).apply {
                set(Calendar.HOUR_OF_DAY, 9)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            }
            alarm.setInexactRepeating(AlarmManager.RTC_WAKEUP, next.timeInMillis, AlarmManager.INTERVAL_DAY, intent)
        }
    }
    override fun onReceive(context: Context, intent: Intent) {
        if (!preferences(context).getBoolean("daily", false)) return
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            setEnabled(context, true)
            return
        }
        if (intent.action != ACTION) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(CHANNEL, "مراجعة مصاريفي", NotificationManager.IMPORTANCE_DEFAULT))
        }
        val open = PendingIntent.getActivity(context, 202, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        try {
            manager.notify(202, builder.setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("مصاريفي")
                .setContentText("راجع رصيدك والاستحقاقات والتنبيهات المالية.")
                .setContentIntent(open).setAutoCancel(true).setVisibility(Notification.VISIBILITY_PRIVATE).build())
        } catch (_: SecurityException) {}
        try{
            val raw=preferences(context).getString("schedule",null)?:return
            val items=JSONArray(DeviceSecrets.unseal(raw))
            val cal=Calendar.getInstance(TimeZone.getTimeZone("Asia/Baghdad"))
            val fmt=SimpleDateFormat("yyyy-MM-dd",Locale.ROOT).apply{timeZone=cal.timeZone}
            val today=fmt.format(cal.time)
            cal.add(Calendar.DAY_OF_YEAR,3)
            val soon=fmt.format(cal.time)
            for(i in 0 until items.length()){
                val item=items.getJSONObject(i)
                val date=item.getString("date")
                if(date!=today&&date!=soon)continue
                val key=item.getString("id")+":"+today
                val id=(key.hashCode() and 0x3fffffff)+1000
                @Suppress("DEPRECATION")
                val notice=if(Build.VERSION.SDK_INT>=26)Notification.Builder(context,CHANNEL) else Notification.Builder(context)
                manager.notify(id,notice.setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle(if(date==today)"استحقاق اليوم" else "استحقاق بعد ثلاثة أيام")
                    .setContentText(item.getString("kind")+" · "+item.getString("name")+" · "+date)
                    .setContentIntent(open).setAutoCancel(true).setVisibility(Notification.VISIBILITY_SECRET).build())
            }
        }catch(_:Exception){}
    }
}
