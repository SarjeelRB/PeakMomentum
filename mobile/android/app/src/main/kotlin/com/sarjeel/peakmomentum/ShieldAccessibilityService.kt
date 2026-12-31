package com.sarjeel.peakmomentum

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import android.view.accessibility.AccessibilityEvent

class ShieldAccessibilityService : AccessibilityService() {

    private var cachedHomePkgs: Set<String> = emptySet()
    private var lastHomeRefreshMs: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        BlockOverlayManager.attachAccessibilityService(this)
        refreshHomeLaunchers()
        Prefs.setLastBlockDebug(this, "Accessibility connected")
        Log.d("PMShield", "Accessibility service connected")
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val pkg = event.packageName?.toString() ?: return

        // Ignore our own overlay window firing TYPE_WINDOW_STATE_CHANGED; only
        // dismiss if the user actually opened MainActivity or BlockActivity.
        if (pkg == packageName) {
            if (BlockOverlayManager.isOwnAppActivity(event.className) ||
                BlockOverlayManager.isOwnAppInForeground
            ) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "opened PeakMomentum")
            }
            return
        }

        if (isSystemOrImePackage(pkg)) return

        if (isHomeLauncher(pkg)) {
            if (BlockOverlayManager.isShowing() &&
                event.isFullScreen &&
                BlockOverlayManager.elapsedSinceShownMs() > 350L
            ) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "went home")
            }
            return
        }

        if (!Prefs.isShieldActive(this)) {
            BlockOverlayManager.dismiss(this, "shield turned off")
            Log.d("PMShield", "Skip $pkg: shield_active is false")
            return
        }
        val isStrictLocked = Prefs.getBlockedApps(this).contains(pkg) ||
            Prefs.isTimedBlocked(this, pkg)
        if (!isStrictLocked && Prefs.isTempAllowed(this, pkg)) {
            if (BlockOverlayManager.isShowingFor(pkg)) {
                BlockOverlayManager.dismiss(this, "temp allowed")
            }
            Log.d("PMShield", "Skip $pkg: temp allowed")
            return
        }

        if (!isPackageBlocked(pkg)) {
            // Only dismiss if the user genuinely switched to another real,
            // user-launchable full-screen app — NEVER dismiss on GMS dialogs,
            // floating sidebars, ad overlays, or system helpers.
            if (BlockOverlayManager.isShowing() &&
                !BlockOverlayManager.isShowingFor(pkg) &&
                event.isFullScreen &&
                BlockOverlayManager.elapsedSinceShownMs() > 1000L &&
                BlockOverlayManager.isLaunchableApp(this, pkg)
            ) {
                BlockOverlayManager.markExitedApp(BlockOverlayManager.currentPackage())
                BlockOverlayManager.dismiss(this, "switched to $pkg")
            }
            return
        }

        // Ignore closing animation events right after user explicitly left this app.
        if (BlockOverlayManager.isInExitBounce(pkg, 1800L)) {
            Log.d("PMShield", "Skip $pkg: within exit bounce window")
            return
        }

        if (BlockOverlayManager.isShowingFor(pkg)) return

        if (Prefs.tryAcquireBlockSlot(this, 800L)) {
            Prefs.incrementBlockedAttempts(this)
            Log.d("PMShield", "Blocking $pkg via AccessibilityService")

            val overlayShown = BlockOverlayManager.show(this, pkg)
            if (overlayShown) {
                Prefs.setLastBlockDebug(this, "Blocked $pkg via a11y overlay")
                return
            }

            val intent = Intent(this, BlockActivity::class.java).apply {
                putExtra(BlockActivity.EXTRA_PACKAGE_NAME, pkg)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            try {
                startActivity(intent)
                Prefs.setLastBlockDebug(this, "Blocked $pkg via a11y activity")
            } catch (e: Exception) {
                Prefs.releaseBlockSlot()
                Prefs.setLastBlockDebug(this, "Block failed $pkg: ${e.javaClass.simpleName}")
                Log.e("PMShield", "Failed to launch BlockActivity for $pkg", e)
            }
        }
    }

    private fun isSystemOrImePackage(pkg: String): Boolean {
        if (pkg == "com.android.systemui") return true
        val lower = pkg.lowercase()
        return lower.contains("inputmethod") ||
            lower.contains("keyboard") ||
            lower == "android"
    }

    private var cachedUsagePkg: String? = null
    private var cachedUsageAtMs: Long = 0L
    private var cachedUsageSnapshot: AppUsageSnapshot = AppUsageSnapshot(0, 0)

    private fun isPackageBlocked(pkg: String): Boolean {
        if (Prefs.getBlockedApps(this).contains(pkg)) return true
        if (Prefs.isTimedBlocked(this, pkg)) return true
        if (Prefs.getActiveStudyParentForPackage(this, pkg) != null) return true
        if (Prefs.isFocusGuardActiveForPackage(this, pkg)) return true

        val limit = Prefs.getLimit(this, pkg) ?: return false
        val usage = Prefs.getUsageToday(this)[pkg]

        val prefsMins = usage?.get("usageMinutes") ?: 0
        val prefsOpens = usage?.get("openCount") ?: 0
        if (prefsMins >= limit.dailyMinutes || prefsOpens > limit.maxOpens) {
            return true
        }

        // Cache Android UsageStatsManager queries for 5s per package to prevent
        // frame drops when apps fire rapid TYPE_WINDOW_STATE_CHANGED events.
        val now = System.currentTimeMillis()
        val sys = if (pkg == cachedUsagePkg && now - cachedUsageAtMs < 5000L) {
            cachedUsageSnapshot
        } else {
            val fresh = UsageHelper.getTodayAppUsage(this, pkg)
            cachedUsagePkg = pkg
            cachedUsageAtMs = now
            cachedUsageSnapshot = fresh
            fresh
        }
        val effectiveMins = maxOf(prefsMins, sys.minutes)
        val effectiveOpens = maxOf(prefsOpens, sys.opens)
        return effectiveMins >= limit.dailyMinutes || effectiveOpens > limit.maxOpens
    }

    private fun refreshHomeLaunchers() {
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
        }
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
        lastHomeRefreshMs = System.currentTimeMillis()
    }

    private fun isHomeLauncher(pkg: String): Boolean {
        val now = System.currentTimeMillis()
        if (cachedHomePkgs.isEmpty() || now - lastHomeRefreshMs > 60_000L) {
            refreshHomeLaunchers()
        }
        return cachedHomePkgs.contains(pkg)
    }

    override fun onInterrupt() {
    }

    override fun onDestroy() {
        BlockOverlayManager.detachAccessibilityService(this)
        BlockOverlayManager.dismiss(this, "a11y destroyed", onlyIfAccessibility = true)
        super.onDestroy()
    }
}
