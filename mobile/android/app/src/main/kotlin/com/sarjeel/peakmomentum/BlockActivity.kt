package com.sarjeel.peakmomentum

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.CountDownTimer
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class BlockActivity : Activity() {

    companion object {
        const val EXTRA_PACKAGE_NAME = "blocked_package_name"
        private const val TEMP_ALLOW_MS = 5 * 60 * 1000L
    }

    private var timer: CountDownTimer? = null
    private var currentPkg: String = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        renderUi(intent?.getStringExtra(EXTRA_PACKAGE_NAME) ?: "")
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        setIntent(intent)
        timer?.cancel()
        renderUi(intent?.getStringExtra(EXTRA_PACKAGE_NAME) ?: "")
    }

    override fun onResume() {
        super.onResume()
        BlockOverlayManager.isOwnAppInForeground = true
        BlockOverlayManager.dismiss()
    }

    override fun onPause() {
        BlockOverlayManager.isOwnAppInForeground = false
        super.onPause()
    }

    override fun onDestroy() {
        timer?.cancel()
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        goHome()
    }

    private fun renderUi(pkg: String) {
        currentPkg = pkg
        val appName = resolveAppName(pkg)
        val limit = Prefs.getLimit(this, pkg)
        val isHardLocked = Prefs.getBlockedApps(this).contains(pkg)
        val parentSource = Prefs.getParentSource(this, pkg)
            ?: Prefs.getActiveStudyParentForPackage(this, pkg)
        val canUseTaskUnlock = Prefs.canBypassWithTask(this, pkg)
        val taskUnlocksUsed = Prefs.getTaskUnlocksUsedToday(this)
        val taskUnlocksLeft = (Prefs.MAX_TASK_UNLOCKS_PER_DAY - taskUnlocksUsed).coerceAtLeast(0)
        val eligibleHabits = if (canUseTaskUnlock && taskUnlocksLeft > 0) {
            Prefs.getEligiblePendingHabits(this)
        } else {
            emptyList()
        }
        val defaultSessionMins = Prefs.getDefaultSessionMinutes(this)
        val tempAllowMs = defaultSessionMins * 60L * 1000L
        val breathingEnabled = limit?.breathingEnabled ?: true
        val delaySeconds = (limit?.delaySeconds ?: Prefs.getDefaultDelaySeconds(this)).coerceAtLeast(1)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0E0E0E"))
            setPadding(64, 64, 64, 64)
        }

        val badge = TextView(this).apply {
            text = "PEAKMOMENTUM SHIELD"
            setTextColor(Color.parseColor("#FF906A"))
            textSize = 12f
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.15f
            gravity = Gravity.CENTER
        }

        val title = TextView(this).apply {
            text = "App blocked"
            setTextColor(Color.WHITE)
            textSize = 32f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(0, 24, 0, 12)
        }

        val focusGuardOn = Prefs.isFocusGuardActiveForPackage(this, pkg)
        val subtitle = TextView(this).apply {
            text = "$appName is currently restricted to protect your focus."
            setTextColor(Color.parseColor("#B0B0B0"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, if (parentSource != null || isHardLocked || focusGuardOn) 12 else 40)
        }

        val restrictionLine = when {
            parentSource != null -> TextView(this).apply {
                text = "Set by $parentSource"
                setTextColor(Color.parseColor("#5EE6A8"))
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, 36)
            }
            isHardLocked -> TextView(this).apply {
                text = "Hard locked · cannot be unlocked here"
                setTextColor(Color.parseColor("#F87171"))
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, 36)
            }
            focusGuardOn -> TextView(this).apply {
                text = "Blocked during your Focus Guard window"
                setTextColor(Color.parseColor("#F87171"))
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, 36)
            }
            else -> null
        }

        val homeBtn = Button(this).apply {
            text = "Go Home"
            setTextColor(Color.parseColor("#1A0A04"))
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#FF906A"))
                cornerRadius = 32f
            }
            setPadding(48, 32, 48, 32)
            setOnClickListener { goHome() }
        }

        val completeTaskBtn = if (canUseTaskUnlock) {
            Button(this).apply {
                val hasUnlocks = taskUnlocksLeft > 0
                val hasHabits = eligibleHabits.isNotEmpty()
                isEnabled = hasUnlocks && hasHabits
                text = when {
                    !hasUnlocks -> "Daily habit unlocks used (${Prefs.MAX_TASK_UNLOCKS_PER_DAY}/${Prefs.MAX_TASK_UNLOCKS_PER_DAY})"
                    !hasHabits -> "No pending habits to unlock with"
                    else -> "Complete a habit (+10 min · $taskUnlocksLeft left)"
                }
                setTextColor(if (isEnabled) Color.parseColor("#FF906A") else Color.parseColor("#7A7A82"))
                textSize = 13.5f
                typeface = Typeface.DEFAULT_BOLD
                background = GradientDrawable().apply {
                    setColor(Color.parseColor("#17171A"))
                    setStroke(2, if (isEnabled) Color.parseColor("#FF906A") else Color.parseColor("#2A2A2F"))
                    cornerRadius = 32f
                }
                setPadding(48, 28, 48, 28)
                setOnClickListener {
                    showHabitUnlockPicker(pkg, eligibleHabits)
                }
            }
        } else null

        val unblockBtn = Button(this).apply {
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
                if (pkg.isNotEmpty() && Prefs.canBypassWithTask(this@BlockActivity, pkg)) {
                    Prefs.setTempAllow(this@BlockActivity, pkg, tempAllowMs)
                    packageManager.getLaunchIntentForPackage(pkg)?.let { startActivity(it) }
                }
                finish()
            }
        }

        val btnParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )

        root.addView(badge)
        root.addView(title)
        root.addView(subtitle)
        if (restrictionLine != null) {
            root.addView(restrictionLine)
        }
        root.addView(homeBtn, btnParams)
        if (completeTaskBtn != null) {
            root.addView(View(this).apply { layoutParams = LinearLayout.LayoutParams(1, 24) })
            root.addView(completeTaskBtn, btnParams)
        }
        if (canUseTaskUnlock) {
            root.addView(View(this).apply { layoutParams = LinearLayout.LayoutParams(1, 24) })
            root.addView(unblockBtn, btnParams)
        }

        setContentView(root)

        if (canUseTaskUnlock && breathingEnabled) {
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

    private fun showHabitUnlockPicker(pkg: String, habits: List<Prefs.PendingHabitItem>) {
        if (habits.isEmpty()) return
        val labels = habits.map { "${it.emoji}  ${it.name}" }.toTypedArray()
        android.app.AlertDialog.Builder(this)
            .setTitle("Complete a habit for +10 min")
            .setItems(labels) { _, which ->
                val chosen = habits.getOrNull(which) ?: return@setItems
                val ok = Prefs.completePendingHabitAndUnlock(this, pkg, chosen.id)
                if (ok) {
                    android.widget.Toast.makeText(
                        this,
                        "${chosen.name} completed! 10 min unlocked.",
                        android.widget.Toast.LENGTH_SHORT
                    ).show()
                    packageManager.getLaunchIntentForPackage(pkg)?.let { startActivity(it) }
                    finish()
                } else {
                    android.widget.Toast.makeText(
                        this,
                        "Could not unlock. Check daily limit or restrictions.",
                        android.widget.Toast.LENGTH_SHORT
                    ).show()
                    renderUi(pkg)
                }
            }
            .setNegativeButton("Cancel", null)
            .show()
    }

    private fun resolveAppName(pkg: String): String {
        if (pkg.isEmpty()) return "This app"
        return try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg
        }
    }

    private fun goHome() {
        BlockOverlayManager.markExitedApp(currentPkg)
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        try {
            startActivity(homeIntent)
        } catch (_: Exception) {
        }
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.LOLLIPOP) {
            finishAndRemoveTask()
        } else {
            finish()
        }
    }
}
