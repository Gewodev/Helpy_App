package com.example.helpy_flutter

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.NumberFormat
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.math.abs

private val spanish = Locale("es", "PE")

private fun number(value: Int): String = NumberFormat.getIntegerInstance(spanish).format(value)

/** Lee una fecha guardada como 20261224. */
private fun SharedPreferences.day(key: String): LocalDate? {
    val value = getInt(key, 0)
    if (value <= 0) return null
    return LocalDate.of(value / 10000, value / 100 % 100, value % 100)
}

private fun Context.open(route: String) = HomeWidgetLaunchIntent.getActivity(
    this,
    MainActivity::class.java,
    Uri.parse("helpy://widget/$route"),
)

/**
 * Base de los widgets. Los datos los guarda la app; aquí solo se dibujan, y
 * lo que es de "hoy" vuelve a cero cuando cambia el día.
 */
abstract class HelpyWidgetProvider : HomeWidgetProvider() {
    protected abstract val layout: Int
    protected abstract val route: String

    protected abstract fun bind(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        today: LocalDate,
        height: Int,
    )

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) render(context, appWidgetManager, id, widgetData)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        render(context, appWidgetManager, appWidgetId, HomeWidgetPlugin.getData(context))
    }

    private fun render(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        data: SharedPreferences,
    ) {
        val views = RemoteViews(context.packageName, layout)
        views.setOnClickPendingIntent(R.id.root, context.open(route))
        val ready = data.getBoolean("ready", false)
        views.setViewVisibility(R.id.content, if (ready) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.empty, if (ready) View.GONE else View.VISIBLE)
        if (ready) {
            // En vertical el alto real es el máximo que informa el lanzador.
            val height = manager.getAppWidgetOptions(id)
                .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            bind(context, views, data, LocalDate.now(), if (height > 0) height else 200)
        }
        manager.updateAppWidget(id, views)
    }
}

class StreakWidgetProvider : HelpyWidgetProvider() {
    override val layout = R.layout.widget_streak
    override val route = "diary"

    private val dots = intArrayOf(
        R.id.dot0, R.id.dot1, R.id.dot2, R.id.dot3, R.id.dot4, R.id.dot5, R.id.dot6,
    )

    override fun bind(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        today: LocalDate,
        height: Int,
    ) {
        val gap = data.day("streak_last")?.let { ChronoUnit.DAYS.between(it, today) }
        val streak = if (gap != null && gap <= 1) data.getInt("streak", 0) else 0
        views.setTextViewText(R.id.streak_value, number(streak))
        views.setTextViewText(
            R.id.streak_caption,
            when {
                streak == 0 -> "Empieza hoy"
                gap != 0L -> "Registra hoy"
                streak == 1 -> "día seguido"
                else -> "días seguidos"
            },
        )
        val week = data.getString("week", "") ?: ""
        val shift = data.day("day")?.let { ChronoUnit.DAYS.between(it, today).toInt() } ?: 7
        dots.forEachIndexed { index, dot ->
            val done = week.getOrNull(index + shift) == '1'
            views.setImageViewResource(
                dot,
                if (done) R.drawable.widget_dot_on else R.drawable.widget_dot_off,
            )
        }
        views.setViewVisibility(R.id.dots, if (height >= 110) View.VISIBLE else View.GONE)
    }
}

class MacrosWidgetProvider : HelpyWidgetProvider() {
    override val layout = R.layout.widget_macros
    override val route = "diary"

    override fun bind(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        today: LocalDate,
        height: Int,
    ) {
        val sameDay = data.day("day") == today
        fun eaten(key: String) = if (sameDay) data.getInt(key, 0) else 0
        fun goal(key: String) = data.getInt(key, 0).coerceAtLeast(1)

        val calories = eaten("kcal")
        val target = goal("kcal_goal")
        views.setProgressBar(R.id.ring, target, calories.coerceIn(0, target), false)
        views.setTextViewText(R.id.ring_value, number(abs(target - calories)))
        views.setTextViewText(
            R.id.ring_caption,
            if (calories > target) "kcal de más" else "kcal quedan",
        )

        fun macro(key: String, value: Int, bar: Int) {
            val amount = eaten(key)
            val limit = goal("${key}_goal")
            views.setTextViewText(value, "$amount/$limit g")
            views.setProgressBar(bar, limit, amount.coerceIn(0, limit), false)
        }
        macro("protein", R.id.protein_value, R.id.protein_bar)
        macro("carbs", R.id.carbs_value, R.id.carbs_bar)
        macro("fat", R.id.fat_value, R.id.fat_bar)
    }
}

class TodayWidgetProvider : HelpyWidgetProvider() {
    override val layout = R.layout.widget_today
    override val route = "diary"

    override fun bind(
        context: Context,
        views: RemoteViews,
        data: SharedPreferences,
        today: LocalDate,
        height: Int,
    ) {
        val sameDay = data.day("day") == today
        val water = if (sameDay) data.getInt("water", 0) else 0
        views.setTextViewText(R.id.water_value, "$water de ${data.getInt("water_goal", 10)}")
        views.setOnClickPendingIntent(
            R.id.water_add,
            HomeWidgetBackgroundIntent.getBroadcast(context, Uri.parse("helpy://water")),
        )

        val due = data.getInt("habits_due", 0)
        views.setTextViewText(
            R.id.habits_value,
            when {
                !sameDay -> "Por ver"
                due == 0 -> "Sin tareas"
                else -> "${data.getInt("habits_done", 0)} de $due"
            },
        )
        val steps = data.getInt("steps", -1)
        views.setTextViewText(
            R.id.steps_value,
            if (sameDay && steps >= 0) number(steps) else "Sin dato",
        )
        val training = data.getString("training", "") ?: ""
        views.setTextViewText(
            R.id.training_value,
            when {
                !sameDay -> "Por ver"
                training.isEmpty() -> "Descanso"
                else -> training
            },
        )
        views.setOnClickPendingIntent(R.id.habits_tile, context.open("habits"))
        views.setOnClickPendingIntent(R.id.training_tile, context.open("training"))
        views.setViewVisibility(R.id.second_row, if (height >= 110) View.VISIBLE else View.GONE)
    }
}
