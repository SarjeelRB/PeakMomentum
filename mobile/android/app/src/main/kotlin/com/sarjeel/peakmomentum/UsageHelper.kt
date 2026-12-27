package com.sarjeel.peakmomentum

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.os.Build
import android.os.Process
import java.util.Calendar

data class AppUsageSnapshot(
    val minutes: Int,
    val opens: Int
)

/**
 * Reads real today's foreground usage and opens for a single package directly
 * from Android's UsageStatsManager so blocking enforces limits accurately even
 * if ShieldService was killed or started after the app was already used today.
 */
object UsageHelper {

    fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager
            ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun getTodayAppUsage(context: Context, targetPkg: String): AppUsageSnapshot {
        if (targetPkg.isEmpty() || !hasUsageAccess(context)) {
            return AppUsageSnapshot(0, 0)
        }
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return AppUsageSnapshot(0, 0)

        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dayStart = cal.timeInMillis
        val now = System.currentTimeMillis()
        if (now <= dayStart) return AppUsageSnapshot(0, 0)

        val resumeType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }
        val pauseType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_PAUSED
        } else {
            @Suppress("DEPRECATION")
            UsageEvents.Event.MOVE_TO_BACKGROUND
        }
        val screenNonInteractiveType = 16
        val activityStoppedType = 23

        var totalMs = 0L
        var opens = 0
        var lastPausedTs = 0L
        var active = false
        var activeClass: String? = null
        var activeStart = 0L

        return try {
            val events = usm.queryEvents(dayStart, now) ?: return AppUsageSnapshot(0, 0)
            val event = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val ts = event.timeStamp
                val pkg = event.packageName
                when (event.eventType) {
                    screenNonInteractiveType -> {
                        if (active) {
                            val s = maxOf(activeStart, dayStart)
                            val e = minOf(ts, now)
                            if (e > s) totalMs += (e - s)
                            lastPausedTs = ts
                            active = false
                            activeClass = null
                        }
                    }
                    resumeType -> {
                        if (pkg == targetPkg) {
                            if (!active) {
                                if (lastPausedTs == 0L || (ts - lastPausedTs) >= 30_000L) {
                                    opens++
                                }
                                active = true
                                activeStart = maxOf(ts, dayStart)
                            }
                            activeClass = event.className
                        } else if (active) {
                            val s = maxOf(activeStart, dayStart)
                            val e = minOf(ts, now)
                            if (e > s) totalMs += (e - s)
                            lastPausedTs = ts
                            active = false
                            activeClass = null
                        }
                    }
                    pauseType, activityStoppedType -> {
                        if (active && pkg == targetPkg) {
                            val cls = event.className
                            val matchesActiveClass =
                                activeClass == null || cls == null || cls == activeClass
                            if (matchesActiveClass) {
                                val s = maxOf(activeStart, dayStart)
                                val e = minOf(ts, now)
                                if (e > s) totalMs += (e - s)
                                lastPausedTs = ts
                                active = false
                                activeClass = null
                            }
                        }
                    }
                }
            }
            if (active) {
                val s = maxOf(activeStart, dayStart)
                if (now > s) totalMs += (now - s)
            }
            AppUsageSnapshot(
                minutes = (totalMs / 60_000L).toInt(),
                opens = opens
            )
        } catch (_: Exception) {
            AppUsageSnapshot(0, 0)
        }
    }
}
