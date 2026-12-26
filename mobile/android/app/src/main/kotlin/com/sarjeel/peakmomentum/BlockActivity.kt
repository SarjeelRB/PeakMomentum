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

    override fun onDestroy() {
        timer?.cancel()
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        goHome()
    }

    private fun renderUi(pkg: String) {
        val appName = resolveAppName(pkg)
        val limit = Prefs.getLimit(this, pkg)
        val parentSource = Prefs.getParentSource(this, pkg)
            ?: Prefs.getActiveStudyParentForPackage(this, pkg)
        val breathingEnabled = limit?.breathingEnabled ?: true
        val delaySeconds = (limit?.delaySeconds ?: 10).coerceAtLeast(1)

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

        val subtitle = TextView(this).apply {
            text = "$appName is currently restricted to protect your focus."
            setTextColor(Color.parseColor("#B0B0B0"))
            textSize = 15f
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, if (parentSource != null) 12 else 40)
        }

        val parentLine = if (parentSource != null) {
            TextView(this).apply {
                text = "Set by $parentSource"
                setTextColor(Color.parseColor("#5EE6A8"))
                textSize = 13f
                typeface = Typeface.DEFAULT_BOLD
                gravity = Gravity.CENTER
                setPadding(0, 0, 0, 36)
            }
        } else null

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

        val unblockBtn = Button(this).apply {
            text = if (breathingEnabled) "Breathe... (${delaySeconds}s)" else "Unblock for 5 min"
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
                if (pkg.isNotEmpty()) {
                    Prefs.setTempAllow(this@BlockActivity, pkg, TEMP_ALLOW_MS)
                    packageManager.getLaunchIntentForPackage(pkg)?.let { startActivity(it) }
                }
                finish()
            }
        }

        val spacer = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(1, 24)
        }

        val btnParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        )

        root.addView(badge)
        root.addView(title)
        root.addView(subtitle)
        if (parentLine != null) {
            root.addView(parentLine)
        }
        root.addView(homeBtn, btnParams)
        if (parentSource == null) {
            root.addView(spacer)
            root.addView(unblockBtn, btnParams)
        }

        setContentView(root)

        if (parentSource == null && breathingEnabled) {
            timer = object : CountDownTimer(delaySeconds * 1000L, 1000L) {
                override fun onTick(millisUntilFinished: Long) {
                    val secs = (millisUntilFinished / 1000L) + 1
                    unblockBtn.text = "Take a breath... (${secs}s)"
                }

                override fun onFinish() {
                    unblockBtn.isEnabled = true
                    unblockBtn.text = "Unblock for 5 min"
                }
            }.start()
        }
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
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        startActivity(homeIntent)
        finish()
    }
}
