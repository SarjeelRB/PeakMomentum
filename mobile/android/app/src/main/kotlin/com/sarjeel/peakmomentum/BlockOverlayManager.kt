package com.sarjeel.peakmomentum

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.CountDownTimer
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Shows a full-screen blocking overlay directly via WindowManager so blocking
 * works even on Android 14–16 / OEM ROMs (ColorOS, Realme UI, MIUI) that
 * silently drop startActivity() calls from background services.
 *
 * Uses TYPE_ACCESSIBILITY_OVERLAY when invoked from ShieldAccessibilityService,
 * or TYPE_APPLICATION_OVERLAY when invoked from ShieldService with overlay permission.
 */
object BlockOverlayManager {

    private val mainHandler = Handler(Looper.getMainLooper())
    private var currentView: View? = null
    private var currentWindowManager: WindowManager? = null
    private var currentPkg: String? = null
    private var timer: CountDownTimer? = null

    @Volatile
    var isOwnAppInForeground: Boolean = false

    @Volatile
    private var lastShownAtMs: Long = 0L

    private val exitTimesByPkg = java.util.concurrent.ConcurrentHashMap<String, Long>()

    @Volatile
    private var lastExitPkg: String? = null

    @Volatile
    private var lastExitAtMs: Long = 0L

    fun isShowing(): Boolean = currentView != null

    fun isShowingFor(pkg: String): Boolean = currentView != null && currentPkg == pkg

    fun currentPackage(): String? = currentPkg

    fun elapsedSinceShownMs(): Long {
        val shownAt = lastShownAtMs
        return if (shownAt == 0L) Long.MAX_VALUE else (System.currentTimeMillis() - shownAt).coerceAtLeast(0L)
    }

    /**
     * Records that the user exited [pkg] (via Go Home, Back, Launcher, or switching apps)
     * so stale UsageEvents / closing animations cannot pop up a second blocking screen.
     */
    fun markExitedApp(pkg: String?) {
        if (pkg.isNullOrEmpty()) return
        val now = System.currentTimeMillis()
        exitTimesByPkg[pkg] = now
        lastExitPkg = pkg
        lastExitAtMs = now
        Log.d("PMShield", "Marked exit for $pkg at $now")
    }

    fun lastExitedAtMs(pkg: String): Long = exitTimesByPkg[pkg] ?: 0L

    fun isInExitBounce(pkg: String, bounceMs: Long = 700L): Boolean {
        val lastPkg = lastExitPkg ?: return false
        if (lastPkg != pkg) return false
        val elapsed = (System.currentTimeMillis() - lastExitAtMs).coerceAtLeast(0L)
        return elapsed < bounceMs
    }

    fun isOwnAppActivity(className: CharSequence?): Boolean {
        val cls = className?.toString() ?: return false
        return cls == MainActivity::class.java.name ||
            cls == BlockActivity::class.java.name ||
            cls.endsWith(".MainActivity") ||
            cls.endsWith(".BlockActivity")
    }

    fun show(context: Context, pkg: String): Boolean {
        val isAccessibility = context is AccessibilityService
        if (!isAccessibility && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(context)
        ) {
            return false
        }

        val appContext = if (isAccessibility) context else context.applicationContext
        val wm = appContext.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            ?: return false

        var shown = false
        val latch = java.util.concurrent.CountDownLatch(1)
        val runBlock = Runnable {
            try {
                if (currentView != null && currentPkg == pkg) {
                    shown = true
                    return@Runnable
                }
                dismissInternal()

                val view = buildOverlayView(appContext, pkg)
                val type = when {
                    isAccessibility -> WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ->
                        WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                    else -> @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
                }

                val params = WindowManager.LayoutParams(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.MATCH_PARENT,
                    type,
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                        WindowManager.LayoutParams.FLAG_FULLSCREEN,
                    PixelFormat.TRANSLUCENT
                ).apply {
                    gravity = Gravity.CENTER
                }

                wm.addView(view, params)
                currentView = view
                currentWindowManager = wm
                currentPkg = pkg
                lastShownAtMs = System.currentTimeMillis()
                shown = true
                Log.d("PMShield", "Overlay shown for $pkg (a11y=$isAccessibility)")
            } catch (e: Exception) {
                Log.e("PMShield", "Overlay addView failed for $pkg (a11y=$isAccessibility)", e)
                shown = false
            } finally {
                latch.countDown()
            }
        }

        if (Looper.myLooper() == Looper.getMainLooper()) {
            runBlock.run()
        } else {
            mainHandler.post(runBlock)
            try {
                latch.await(1200L, java.util.concurrent.TimeUnit.MILLISECONDS)
            } catch (_: InterruptedException) {
            }
        }
        return shown
    }

    fun dismiss() {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            dismissInternal()
        } else {
            mainHandler.post { dismissInternal() }
        }
    }

    private fun dismissInternal() {
        timer?.cancel()
        timer = null
        val view = currentView
        val wm = currentWindowManager
        val dismissedPkg = currentPkg
        currentView = null
        currentWindowManager = null
        currentPkg = null
        if (view != null && wm != null) {
            try {
                wm.removeView(view)
                Log.d("PMShield", "Overlay dismissed for $dismissedPkg")
            } catch (_: Exception) {
            }
        }
    }

    private fun navigateHome(context: Context) {
        markExitedApp(currentPkg)
        dismissInternal()
        if (context is AccessibilityService) {
            if (context.performGlobalAction(AccessibilityService.GLOBAL_ACTION_HOME)) {
                return
            }
        }
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        try {
            context.startActivity(homeIntent)
        } catch (_: Exception) {
        }
    }

    private fun buildOverlayView(context: Context, pkg: String): View {
        val appName = resolveAppName(context, pkg)
        val limit = Prefs.getLimit(context, pkg)
        val isHardLocked = Prefs.getBlockedApps(context).contains(pkg)
        val parentSource = Prefs.getParentSource(context, pkg)
            ?: Prefs.getActiveStudyParentForPackage(context, pkg)
        val focusGuardOn = Prefs.isFocusGuardActiveForPackage(context, pkg)
        val canBypass = Prefs.canBypassWithTask(context, pkg)
        val defaultSessionMins = Prefs.getDefaultSessionMinutes(context)
        val tempAllowMs = defaultSessionMins * 60L * 1000L
        val breathingEnabled = limit?.breathingEnabled ?: true
        val delaySeconds = (limit?.delaySeconds ?: Prefs.getDefaultDelaySeconds(context)).coerceAtLeast(1)

        val root = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#FA0E0E0E"))
            setPadding(64, 96, 64, 96)
            isClickable = true
            isFocusable = true
            isFocusableInTouchMode = true
            setOnKeyListener { _, keyCode, event ->
                if (keyCode == android.view.KeyEvent.KEYCODE_BACK &&
                    event.action == android.view.KeyEvent.ACTION_UP
                ) {
                    navigateHome(context)
                    true
                } else {
                    false
                }
            }
            requestFocus()
        }

        val badge = TextView(context).apply {
            text = "PEAKMOMENTUM SHIELD"
            setTextColor(Color.parseColor("#FF906A"))
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.15f
            gravity = Gravity.CENTER
        }

        val title = TextView(context).apply {
            text = "App blocked"
            setTextColor(Color.WHITE)
            textSize = 32f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 12)
        }

        val reason = when {
            parentSource != null -> "Set by $parentSource"
            isHardLocked -> "Hard locked · cannot be unlocked here"
            focusGuardOn -> "Blocked during your Focus Guard window"
            else -> "$appName passed its daily limit."
        }
        val subtitle = TextView(context).apply {
            text = reason
            setTextColor(Color.parseColor("#B0B0B0"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, 40)
        }

        val btnParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )

        val homeBtn = Button(context).apply {
            text = "Go Home"
            setTextColor(Color.parseColor("#1A0A04"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF906A"))
                cornerRadius = 32f
            }
            setPadding(48, 32, 48, 32)
            setOnClickListener {
                navigateHome(context)
            }
        }

        root.addView(badge)
        root.addView(title)
        root.addView(subtitle)
        root.addView(homeBtn, btnParams)

        if (canBypass) {
            val taskBtn = Button(context).apply {
                text = "Complete a habit (+10 min)"
                setTextColor(Color.parseColor("#FF906A"))
                textSize = 13.5f
                typeface = Typeface.DEFAULT_BOLD
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#17171A"))
                    setStroke(2, Color.parseColor("#FF906A"))
                    cornerRadius = 32f
                }
                setPadding(48, 28, 48, 28)
                setOnClickListener {
                    markExitedApp(pkg)
                    dismissInternal()
                    val intent = Intent(context, BlockActivity::class.java).apply {
                        putExtra(BlockActivity.EXTRA_PACKAGE_NAME, pkg)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                    }
                    try {
                        context.startActivity(intent)
                    } catch (_: Exception) {
                    }
                }
            }
            root.addView(View(context).apply { layoutParams = LinearLayout.LayoutParams(1, 24) })
            root.addView(taskBtn, btnParams)

            val unblockBtn = Button(context).apply {
                text = if (breathingEnabled) "Breathe... (${delaySeconds}s)" else "Unblock for $defaultSessionMins min"
                isEnabled = !breathingEnabled
                setTextColor(Color.WHITE)
                textSize = 13f
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#1F1F1F"))
                    setStroke(2, Color.parseColor("#333333"))
                    cornerRadius = 32f
                }
                setPadding(48, 28, 48, 28)
                setOnClickListener {
                    if (Prefs.canBypassWithTask(context, pkg)) {
                        Prefs.setTempAllow(context, pkg, tempAllowMs)
                    }
                    dismissInternal()
                }
            }
            root.addView(View(context).apply { layoutParams = LinearLayout.LayoutParams(1, 24) })
            root.addView(unblockBtn, btnParams)

            if (breathingEnabled) {
                timer = object : CountDownTimer(delaySeconds * 1000L, 1000L) {
                    override fun onTick(millisUntilFinished: Long) {
                        val secs = (millisUntilFinished / 1000L) + 1
                        unblockBtn.text = "Take a breath... (${secs}s)"
                    }

                    override fun onFinish() {
                        unblockBtn.isEnabled = true
                        unblockBtn.text = "Unblock for $defaultSessionMins min"
                    }
                }.start()
            }
        }

        return root
    }

    private fun resolveAppName(context: Context, pkg: String): String {
        if (pkg.isEmpty()) return "This app"
        return try {
            val info = context.packageManager.getApplicationInfo(pkg, 0)
            context.packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg
        }
    }
}
