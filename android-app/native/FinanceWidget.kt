
package com.durghamrabee.masarefi

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class FinanceWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
    }
    companion object {
        private fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val balance = context.getSharedPreferences("masarefi_widget", Context.MODE_PRIVATE).getString("balance", null)
            for (id in ids) {
                val view = RemoteViews(context.packageName, R.layout.finance_widget)
                view.setTextViewText(R.id.widget_balance, balance ?: "الرصيد مخفي")
                val open = PendingIntent.getActivity(context, 301, Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                view.setOnClickPendingIntent(R.id.widget_open, open)
                for ((button, action, code) in listOf(Triple(R.id.widget_income,"income",302),Triple(R.id.widget_expense,"expense",303))) {
                    val quick=PendingIntent.getActivity(context,code,Intent(context,MainActivity::class.java)
                        .putExtra("quick_action",action).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                    view.setOnClickPendingIntent(button,quick)
                }
                manager.updateAppWidget(id, view)
            }
        }
        fun updateBalance(context: Context, balance: String?) {
            val editor = context.getSharedPreferences("masarefi_widget", Context.MODE_PRIVATE).edit()
            if (balance == null) editor.remove("balance") else editor.putString("balance", balance)
            editor.apply()
            val manager = AppWidgetManager.getInstance(context)
            render(context, manager, manager.getAppWidgetIds(ComponentName(context, FinanceWidget::class.java)))
        }
    }
}
