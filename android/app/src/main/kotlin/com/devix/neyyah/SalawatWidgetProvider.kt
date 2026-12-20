package com.devix.neyyah

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar

/**
 * A salawat counter on the home screen. Tapping the circle counts one
 * salawat without opening the app; the count is the app's own (see
 * SalawatRepositoryImpl), so both always show the same number.
 */
class SalawatWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_COUNT) {
            SalawatStore.add(context)
            refreshAll(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val lang = widgetData.getString("lang", "ar") ?: "ar"
        val today = SalawatStore.today(context)
        // The goal the app got from the server; 100 until it has one.
        val goal = widgetData.getString("salawat_goal", null)?.toLongOrNull()
            ?.takeIf { it > 0 } ?: SalawatStore.DAILY_GOAL
        val caption = when {
            today == 0L -> widgetData.getString("salawat_start", null)
                ?: context.getString(R.string.salawat_widget_start)
            today >= goal -> (widgetData.getString("salawat_goal_done", null)
                ?: context.getString(R.string.salawat_widget_goal_done))
                .replace("{n}", numeral(today, lang))
            else -> (widgetData.getString("salawat_progress", null)
                ?: context.getString(R.string.salawat_widget_progress))
                .replace("{n}", numeral(today, lang))
                .replace("{m}", numeral(goal, lang))
        }

        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.salawat_widget_layout).apply {
                widgetData.getString("salawat_title", null)?.let { setTextViewText(R.id.salawat_title, it) }
                widgetData.getString("salawat_phrase", null)?.let { setTextViewText(R.id.salawat_phrase, it) }
                setTextViewText(R.id.salawat_count, if (today == 0L) "ﷺ" else numeral(today, lang))
                setTextViewTextSize(
                    R.id.salawat_count,
                    android.util.TypedValue.COMPLEX_UNIT_SP,
                    if (today == 0L) 26f else if (today >= 1000) 17f else 22f,
                )
                setTextViewText(R.id.salawat_caption, caption)
                setProgressBar(
                    R.id.salawat_ring,
                    goal.toInt(),
                    today.coerceAtMost(goal).toInt(),
                    false,
                )
                setOnClickPendingIntent(R.id.salawat_button, countIntent(context))
                setOnClickPendingIntent(
                    R.id.salawat_container,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("niyyah://intention/salawat"),
                    ),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun countIntent(context: Context): PendingIntent {
        val intent = Intent(context, SalawatWidgetProvider::class.java).setAction(ACTION_COUNT)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    private fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, SalawatWidgetProvider::class.java))
        onUpdate(context, manager, ids, HomeWidgetPlugin.getData(context))
    }

    /** Arabic-Indic digits in Arabic, as in the app. */
    private fun numeral(n: Long, lang: String): String {
        val text = n.toString()
        if (lang != "ar") return text
        return text.map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")
    }

    companion object {
        const val ACTION_COUNT = "com.devix.neyyah.action.SALAWAT_COUNT"
    }
}

/**
 * Reads and writes the counter where the Flutter app keeps it: the
 * `FlutterSharedPreferences` file, keys prefixed with `flutter.`.
 */
object SalawatStore {
    const val DAILY_GOAL = 100L
    private const val FILE = "FlutterSharedPreferences"
    private const val DAY = "flutter.salawat_day"
    private const val TODAY = "flutter.salawat_today"
    private const val TOTAL = "flutter.salawat_total"

    private fun prefs(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** The local day as the app writes it, `yyyy-MM-dd`. */
    private fun day(): String {
        val c = Calendar.getInstance()
        return String.format(
            java.util.Locale.US,
            "%04d-%02d-%02d",
            c.get(Calendar.YEAR),
            c.get(Calendar.MONTH) + 1,
            c.get(Calendar.DAY_OF_MONTH),
        )
    }

    fun today(context: Context): Long {
        val p = prefs(context)
        return if (p.getString(DAY, null) == day()) p.getLong(TODAY, 0L) else 0L
    }

    fun add(context: Context) {
        val p = prefs(context)
        p.edit()
            .putString(DAY, day())
            .putLong(TODAY, today(context) + 1)
            .putLong(TOTAL, p.getLong(TOTAL, 0L) + 1)
            .commit()
    }
}
