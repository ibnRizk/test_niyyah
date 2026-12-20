package com.devix.neyyah

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar

/**
 * Shows one intention for the current part of the day. The app saves the
 * texts per slot; the Hijri date is computed here, so the widget stays right
 * even when the app has not run for a while.
 */
class NiyyahWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = Calendar.getInstance()
        val slot = slotFor(now.get(Calendar.HOUR_OF_DAY))
        val lang = widgetData.getString("lang", "ar") ?: "ar"
        val moment = widgetData.getString("slot_${slot}_moment", "") ?: ""
        val intentions = (widgetData.getString("slot_${slot}_intentions", "") ?: "")
            .split("\n")
            .filter { it.isNotBlank() }
        val intention = intentions.getOrNull(now.get(Calendar.DAY_OF_YEAR) % intentions.size.coerceAtLeast(1))
        val wird = wirdFor(now.get(Calendar.HOUR_OF_DAY))
        val wirdLabel = widgetData.getString("wird_${wird.id}", null) ?: context.getString(wird.label)

        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.niyyah_widget_layout).apply {
                setTextViewText(R.id.widget_moment, moment)
                if (intention != null) setTextViewText(R.id.widget_intention, intention)
                val date = hijriToday(lang)
                setTextViewText(R.id.widget_hijri, date)
                setViewVisibility(R.id.widget_hijri, if (date.isEmpty()) View.GONE else View.VISIBLE)
                setTextViewText(R.id.widget_wird_label, wirdLabel)
                setImageViewResource(R.id.widget_wird_icon, wird.icon)
                setOnClickPendingIntent(
                    R.id.widget_wird,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("niyyah://adhkar/${wird.id}"),
                    ),
                )
                setOnClickPendingIntent(
                    R.id.widget_container,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("niyyah://intention/$slot"),
                    ),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /** A wird the button can open; [id] is its `AdhkarPeriod` name in Dart. */
    private enum class Wird(val id: String, val label: Int, val icon: Int) {
        MORNING("morning", R.string.widget_wird_morning, R.drawable.ic_widget_sun),
        EVENING("evening", R.string.widget_wird_evening, R.drawable.ic_widget_moon),
        SLEEP("sleep", R.string.widget_wird_sleep, R.drawable.ic_widget_sleep),
    }

    /** Mirrors widgetWirdAt in Dart: there is always a wird to open. */
    private fun wirdFor(hour: Int): Wird = when (hour) {
        in 4..11 -> Wird.MORNING
        in 12..20 -> Wird.EVENING
        else -> Wird.SLEEP
    }

    /** Mirrors IntentionPicker.categoryIdForTime in Dart. */
    private fun slotFor(hour: Int): String = when (hour) {
        in 4..8 -> "day"
        in 9..11 -> "work"
        in 12..14 -> "food"
        in 15..17 -> "study"
        in 18..20 -> "family"
        else -> "sleep"
    }

    private fun hijriToday(lang: String): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return ""
        return try {
            val locale = android.icu.util.ULocale("$lang@calendar=islamic-umalqura")
            val pattern = if (lang == "ar") "EEEE d MMMM y" else "EEEE, d MMMM y"
            android.icu.text.SimpleDateFormat(pattern, locale).format(java.util.Date())
        } catch (e: Exception) {
            ""
        }
    }
}
