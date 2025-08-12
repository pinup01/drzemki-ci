package com.example.drzemki

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter

class SleepWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val ACTION_TOGGLE = "com.example.drzemki.ACTION_TOGGLE"
        private const val PREFS_NAME = "com.example.drzemki.SLEEP_PREFS"
        private const val PREFS_KEY = "sleep_events_v1"
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_TOGGLE -> {
                toggleEvent(context)
                updateAllWidgets(context)
            }
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        updateAllWidgets(context)
    }

    private fun updateAllWidgets(context: Context) {
        val mgr = AppWidgetManager.getInstance(context)
        val comp = ComponentName(context, SleepWidgetProvider::class.java)
        val ids = mgr.getAppWidgetIds(comp)
        for (id in ids) updateWidget(context, id, mgr)
    }

    private fun updateWidget(context: Context, appWidgetId: Int, appWidgetManager: AppWidgetManager) {
        val views = RemoteViews(context.packageName, R.layout.widget_sleep_one_button)
        val lastType = getLastEventType(context)
        val nextType = if (lastType == "sleep") "wake" else "sleep"
        val buttonLabel = if (nextType == "sleep") "🌙 Zasnął" else "☀️ Obudził się"
        views.setTextViewText(R.id.btn_toggle_text, buttonLabel)

        val toggleIntent = Intent(context, SleepWidgetProvider::class.java).apply { action = ACTION_TOGGLE }
        val togglePending = PendingIntent.getBroadcast(context, 0, toggleIntent, PendingIntent.FLAG_IMMUTABLE)
        views.setOnClickPendingIntent(R.id.btn_toggle, togglePending)

        val lastText = getLastEventText(context)
        views.setTextViewText(R.id.txt_last, lastText)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun toggleEvent(context: Context) {
        val lastType = getLastEventType(context)
        val nextType = if (lastType == "sleep") "wake" else "sleep"
        addEvent(context, nextType)
    }

    private fun addEvent(context: Context, type: String) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY, null)
        val arr = if (raw != null) JSONArray(raw) else JSONArray()
        val obj = JSONObject()
        obj.put("timestamp", Instant.now().toString())
        obj.put("type", type)
        arr.put(obj)
        prefs.edit().putString(PREFS_KEY, arr.toString()).apply()
    }

    private fun getLastEventType(context: Context): String? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY, null)
        return if (raw != null) {
            val arr = JSONArray(raw)
            if (arr.length() > 0) arr.getJSONObject(arr.length() - 1).getString("type") else null
        } else null
    }

    private fun getLastEventText(context: Context): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(PREFS_KEY, null)
        return if (raw != null) {
            val arr = JSONArray(raw)
            if (arr.length() > 0) {
                val last = arr.getJSONObject(arr.length() - 1)
                val t = Instant.parse(last.getString("timestamp"))
                val fmt = DateTimeFormatter.ofPattern("dd.MM HH:mm").withZone(ZoneId.systemDefault())
                val label = if (last.getString("type") == "sleep") "Zasnął: " else "Obudził się: "
                "$label${fmt.format(t)}"
            } else "Brak wpisów"
        } else "Brak wpisów"
    }
}
