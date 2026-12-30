package com.sarjeel.peakmomentum

import android.app.AppOpsManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.Process
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class ShieldService : Service() {

    companion object {
        private const val CHANNEL_ID = "pm_shield_channel"
        private const val NOTIFICATION_ID = 1001
        private const val POLL_INTERVAL_MS = 700L
    }

    private val serviceJob = SupervisorJob()
    private val scope = CoroutineScope(Dispatchers.Default + serviceJob)
    private var monitorJob: Job? = null

    private var lastForegroundPkg: String? = null
    private var lastTickTime: Long = 0L
    private var lastBlockedTime: Long = 0L
    private var wasInteractive: Boolean = true
    private var lastSystemUsageCheckMs: Long = 0L
    private var lastCheckedSysPkg: String? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!Prefs.isShieldActive(this)) {
            stopSelf()
            return START_NOT_STICKY
        }

        createNotificationChannel()
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        startMonitoring()
        return START_STICKY
    }

    override fun onDestroy() {
        monitorJob?.cancel()
        serviceJob.cancel()
        super.onDestroy()
    }

    private fun startMonitoring() {
        if (monitorJob?.isActive == true) return
        lastTickTime = System.currentTimeMillis()
        wasInteractive = isScreenInteractive()
        monitorJob = scope.launch {
            while (isActive) {
                try {
                    if (!Prefs.isShieldActive(this@ShieldService)) {
                        stopSelf()
                        break
                    }
                    if (hasUsageStatsPermission()) {
                        checkForegroundApp()
                    }
                } catch (_: Exception) {
                }
                delay(POLL_INTERVAL_MS)
            }
        }
    }

    private fun isScreenInteractive(): Boolean {
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
        return pm.isInteractive
    }

    private var cachedHomePkgs: Set<String> = emptySet()
    private var lastHomeRefreshMs: Long = 0L

    private data class ForegroundInfo(val pkg: String, val resumedAtMs: Long)

    private fun checkForegroundApp() {
        val now = System.currentTimeMillis()
        if (!isScreenInteractive()) {
            lastForegroundPkg = null
            lastTickTime = now
            wasInteractive = false
            return
        }
        if (!wasInteractive) {
            wasInteractive = true
            lastTickTime = now
            return
        }

        val deltaMs = (now - lastTickTime).coerceIn(0L, 2000L)
        lastTickTime = now

        val fg = queryLatestForeground(now)
        if (fg == null) {
            // App was paused/stopped or no active foreground app — never re-block stale app!
            lastForegroundPkg = null
            return
        }
        val fgPkg = fg.pkg
        if (isSystemOrImePackage(fgPkg)) {
            return
        }
        if (fgPkg == packageName) {
            if (BlockOverlayManager.isOwnAppInForeground) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "opened PeakMomentum")
            }
            lastForegroundPkg = null
            return
        }
        if (isHomeLauncherPackage(fgPkg)) {
            if (BlockOverlayManager.isShowing() && BlockOverlayManager.elapsedSinceShownMs() > 350L) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "went home (service)")
            }
            lastForegroundPkg = null
            return
        }

        // Ignore closing-animation bounces and stale ACTIVITY_RESUMED entries briefly
        // right after an explicit exit, so ghost overlays never flash on Home while
        // real reopens still block immediately.
        if (BlockOverlayManager.isInExitBounce(fgPkg, 1800L) ||
            BlockOverlayManager.shouldIgnoreStaleResume(fgPkg, fg.resumedAtMs)
        ) {
            lastForegroundPkg = null
            return
        }

        if (fgPkg != lastForegroundPkg) {
            lastForegroundPkg = fgPkg
            Prefs.incrementOpenCount(this, fgPkg)
        }

        Prefs.addUsageMs(this, fgPkg, deltaMs)

        val blockedSet = Prefs.getBlockedApps(this)
        val isStrictLocked = blockedSet.contains(fgPkg) || Prefs.isTimedBlocked(this, fgPkg)
        if (!isStrictLocked && Prefs.isTempAllowed(this, fgPkg)) {
            if (BlockOverlayManager.isShowingFor(fgPkg)) {
                BlockOverlayManager.dismiss(this, "temp allowed")
            }
            return
        }

        val studyParent = Prefs.getActiveStudyParentForPackage(this, fgPkg)
        val limit = Prefs.getLimit(this, fgPkg)
        val usageMap = Prefs.getUsageToday(this)[fgPkg]
        var usageMins = usageMap?.get("usageMinutes") ?: 0
        var opens = usageMap?.get("openCount") ?: 0

        val hitPrefsLimit = limit != null &&
            (usageMins >= limit.dailyMinutes || opens > limit.maxOpens)
        if (limit != null && !hitPrefsLimit && (now - lastSystemUsageCheckMs > 5000L || fgPkg != lastCheckedSysPkg)) {
            lastSystemUsageCheckMs = now
            lastCheckedSysPkg = fgPkg
            val sys = UsageHelper.getTodayAppUsage(this, fgPkg)
            usageMins = maxOf(usageMins, sys.minutes)
            opens = maxOf(opens, sys.opens)
        }

        val isBlocked = blockedSet.contains(fgPkg) ||
            Prefs.isTimedBlocked(this, fgPkg) ||
            studyParent != null ||
            Prefs.isFocusGuardActiveForPackage(this, fgPkg) ||
            (limit != null && (usageMins >= limit.dailyMinutes || opens > limit.maxOpens))

        if (!isBlocked) {
            if (BlockOverlayManager.isShowing() &&
                !BlockOverlayManager.isShowingFor(fgPkg) &&
                BlockOverlayManager.elapsedSinceShownMs() > 1000L &&
                BlockOverlayManager.isLaunchableApp(this, fgPkg)
            ) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "switched to $fgPkg (service)")
            }
            return
        }

        if (BlockOverlayManager.isShowingFor(fgPkg)) return

        if (Prefs.tryAcquireBlockSlot(this, 800L)) {
            lastBlockedTime = now
            Prefs.incrementBlockedAttempts(this)
            triggerBlock(fgPkg)
        }
    }

    private fun queryLatestForeground(now: Long): ForegroundInfo? {
        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager ?: return null
        val events = usm.queryEvents(now - 120_000L, now) ?: return null
        val event = UsageEvents.Event()

        var latestResumePkg: String? = null
        var latestResumeTs = 0L
        var sawRelevantEvent = false
        val latestPauseTsByPkg = mutableMapOf<String, Long>()

        @Suppress("DEPRECATION")
        val resumeType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_RESUMED
        } else {
            UsageEvents.Event.MOVE_TO_FOREGROUND
        }

        @Suppress("DEPRECATION")
        val pauseType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            UsageEvents.Event.ACTIVITY_PAUSED
        } else {
            UsageEvents.Event.MOVE_TO_BACKGROUND
        }

        val isStoppedEvent = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            val ts = event.timeStamp
            val evType = event.eventType
            if (evType == resumeType) {
                sawRelevantEvent = true
                if (ts >= latestResumeTs) {
                    latestResumeTs = ts
                    latestResumePkg = pkg
                }
            } else if (evType == pauseType ||
                (isStoppedEvent && evType == UsageEvents.Event.ACTIVITY_STOPPED)
            ) {
                sawRelevantEvent = true
                val prev = latestPauseTsByPkg[pkg] ?: 0L
                if (ts >= prev) {
                    latestPauseTsByPkg[pkg] = ts
                }
            }
        }

        if (latestResumePkg != null) {
            val pausedAt = latestPauseTsByPkg[latestResumePkg] ?: 0L
            // If the most recently resumed app has since paused/stopped, no app is active.
            if (pausedAt >= latestResumeTs) {
                return null
            }
            return ForegroundInfo(latestResumePkg, latestResumeTs)
        }

        // Only use queryUsageStats fallback when there were NO lifecycle events at all
        // in the last 2 minutes (e.g. user stayed in one app without switching).
        if (sawRelevantEvent) return null

        val stats = usm.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY,
            now - 120_000L,
            now
        ) ?: return null
        var bestPkg: String? = null
        var bestUsed = 0L
        for (stat in stats) {
            if (stat.lastTimeUsed > bestUsed) {
                bestUsed = stat.lastTimeUsed
                bestPkg = stat.packageName
            }
        }
        return if (bestPkg != null && bestUsed > 0L) ForegroundInfo(bestPkg, bestUsed) else null
    }

    private fun isSystemOrImePackage(pkg: String): Boolean {
        if (pkg == "com.android.systemui") return true
        val lower = pkg.lowercase()
        return lower.contains("inputmethod") ||
            lower.contains("keyboard") ||
            lower == "android"
    }

    private fun isHomeLauncherPackage(pkg: String): Boolean {
        val now = System.currentTimeMillis()
        if (cachedHomePkgs.isEmpty() || now - lastHomeRefreshMs > 60_000L) {
            val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
            val pkgs = mutableSetOf<String>()
            val resolves = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    homeIntent,
                    PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.queryIntentActivities(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
            }
            for (ri in resolves) {
                ri.activityInfo?.packageName?.let { pkgs.add(it) }
            }
            cachedHomePkgs = pkgs
            lastHomeRefreshMs = now
        }
        return cachedHomePkgs.contains(pkg)
    }

    private fun triggerBlock(pkg: String) {
        if (BlockOverlayManager.isInExitBounce(pkg, 1800L)) return
        if (BlockOverlayManager.isShowingFor(pkg)) return
        val overlayShown = BlockOverlayManager.show(this, pkg)
        if (overlayShown) {
            Prefs.setLastBlockDebug(this, "Blocked $pkg via service overlay")
            android.util.Log.d("PMShield", "Blocking $pkg via ShieldService overlay")
            return
        }

        val blockIntent = Intent(this, BlockActivity::class.java).apply {
            putExtra(BlockActivity.EXTRA_PACKAGE_NAME, pkg)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        try {
            android.util.Log.d("PMShield", "Blocking $pkg via ShieldService activity")
            startActivity(blockIntent)
            Prefs.setLastBlockDebug(this, "Blocked $pkg via service activity")
        } catch (e: Exception) {
            Prefs.releaseBlockSlot()
            Prefs.setLastBlockDebug(this, "Service block failed $pkg: ${e.javaClass.simpleName}")
            android.util.Log.e("PMShield", "ShieldService failed to launch BlockActivity for $pkg", e)
        }
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "PeakMomentum Shield",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Active app protection and usage monitoring"
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm?.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        return builder
            .setContentTitle("PeakMomentum Shield Active")
            .setContentText("Protecting your focus and app limits")
            .setSmallIcon(R.drawable.ic_stat_peakmomentum)
            .setColor(resources.getColor(R.color.notification_accent, theme))
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .build()
    }
}
