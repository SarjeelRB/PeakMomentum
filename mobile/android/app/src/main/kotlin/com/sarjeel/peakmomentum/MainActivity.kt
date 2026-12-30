package com.sarjeel.peakmomentum

import android.Manifest
import android.app.AppOpsManager
import android.app.KeyguardManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.util.Base64
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.util.Calendar

class MainActivity : FlutterActivity() {

    companion object {
        const val EXTRA_OPEN_TAB = "open_tab"
        const val EXTRA_UNLOCK_PACKAGE = "unlock_package"
        private const val CHANNEL = "peakmomentum/shield"
        private const val VOICE_CHANNEL = "peakmomentum/voice"
        private const val SECURITY_CHANNEL = "peakmomentum/security"
        private const val REQ_RECORD_AUDIO = 4201
        private const val REQ_SPEECH_RECOGNITION = 4202
        private const val REQ_DEVICE_CREDENTIAL = 4203
    }

    private var pendingVoiceResult: MethodChannel.Result? = null
    private var pendingVoiceLocale: String = "en-IN"
    private var voiceChannel: MethodChannel? = null
    private var speechRecognizer: SpeechRecognizer? = null
    private var lastPartialTranscript: String = ""
    private var pendingSecurityResult: MethodChannel.Result? = null
    private var shieldChannel: MethodChannel? = null
    private var pendingOpenTab: Int? = null
    private var pendingUnlockPackage: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        handleNavigationIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleNavigationIntent(intent)
    }

    private fun handleNavigationIntent(intent: Intent?) {
        if (intent == null) return
        val tabName = intent.getStringExtra(EXTRA_OPEN_TAB) ?: return
        val pkg = intent.getStringExtra(EXTRA_UNLOCK_PACKAGE)
        intent.removeExtra(EXTRA_OPEN_TAB)
        intent.removeExtra(EXTRA_UNLOCK_PACKAGE)
        if (tabName == "habits") {
            pendingOpenTab = 0
            if (!pkg.isNullOrEmpty()) {
                pendingUnlockPackage = pkg
            }
            shieldChannel?.invokeMethod(
                "openTab",
                mapOf(
                    "tab" to 0,
                    "package" to (pendingUnlockPackage ?: ""),
                    "appName" to resolveAppName(pendingUnlockPackage ?: ""),
                ),
            )
        }
    }

    override fun onResume() {
        super.onResume()
        BlockOverlayManager.isOwnAppInForeground = true
        BlockOverlayManager.dismiss(this, "opened PeakMomentum")
    }

    override fun onPause() {
        BlockOverlayManager.isOwnAppInForeground = false
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        shieldChannel = channel
        channel
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasUsageAccess" -> result.success(hasUsageAccess())
                    "hasOverlayPermission" -> result.success(hasOverlayPermission())
                    "hasNotificationPermission" -> result.success(hasNotificationPermission())
                    "hasAccessibilityPermission" -> result.success(hasAccessibilityPermission())
                    "isBatteryOptimizationIgnored" -> result.success(isBatteryOptimizationIgnored())
                    "openUsageSettings" -> {
                        openUsageSettings()
                        result.success(true)
                    }
                    "openOverlaySettings" -> {
                        openOverlaySettings()
                        result.success(true)
                    }
                    "openNotificationSettings" -> {
                        openNotificationSettings()
                        result.success(true)
                    }
                    "openAccessibilitySettings" -> {
                        openAccessibilitySettings()
                        result.success(true)
                    }
                    "requestBatteryExemption" -> {
                        requestBatteryExemption()
                        result.success(true)
                    }
                    "getInstalledApps" -> {
                        CoroutineScope(Dispatchers.IO).launch {
                            val apps = loadInstalledApps()
                            withContext(Dispatchers.Main) {
                                result.success(apps)
                            }
                        }
                    }
                    "setBlockedApps" -> {
                        @Suppress("UNCHECKED_CAST")
                        val packages = call.arguments as? List<String> ?: emptyList()
                        Prefs.setBlockedApps(this, packages)
                        android.util.Log.d("PMShield", "setBlockedApps: ${packages.size}")
                        result.success(true)
                    }
                    "setTimedBlocks" -> {
                        @Suppress("UNCHECKED_CAST")
                        val raw = call.arguments as? Map<String, Any?> ?: emptyMap()
                        val blocks = mutableMapOf<String, Long>()
                        for ((pkg, v) in raw) {
                            val untilMs = (v as? Number)?.toLong() ?: 0L
                            if (pkg.isNotEmpty() && untilMs > 0L) {
                                blocks[pkg] = untilMs
                            }
                        }
                        Prefs.setTimedBlocks(this, blocks)
                        android.util.Log.d("PMShield", "setTimedBlocks: ${blocks.size}")
                        result.success(true)
                    }
                    "setLimits" -> {
                        @Suppress("UNCHECKED_CAST")
                        val limits = call.arguments as? Map<String, Map<String, Any?>> ?: emptyMap()
                        Prefs.setLimits(this, limits)
                        android.util.Log.d("PMShield", "setLimits: ${limits.size}")
                        result.success(true)
                    }
                    "setParentLimitSources" -> {
                        @Suppress("UNCHECKED_CAST")
                        val sources = call.arguments as? Map<String, String> ?: emptyMap()
                        Prefs.setParentSources(this, sources)
                        result.success(true)
                    }
                    "setStudySchedules" -> {
                        @Suppress("UNCHECKED_CAST")
                        val schedules = call.arguments as? List<Map<String, Any?>> ?: emptyList()
                        Prefs.setStudySchedules(this, schedules)
                        result.success(true)
                    }
                    "getUsageSummary" -> {
                        val dateMillis = when (val arg = call.arguments) {
                            is Number -> arg.toLong()
                            is Map<*, *> -> (arg["dateMillis"] as? Number)?.toLong() ?: System.currentTimeMillis()
                            else -> System.currentTimeMillis()
                        }
                        CoroutineScope(Dispatchers.IO).launch {
                            val summary = computeUsageSummary(dateMillis)
                            withContext(Dispatchers.Main) {
                                result.success(summary)
                            }
                        }
                    }
                    "startShield" -> {
                        Prefs.setShieldActive(this, true)
                        try {
                            val intent = Intent(this, ShieldService::class.java)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(intent)
                            } else {
                                startService(intent)
                            }
                        } catch (e: Exception) {
                            android.util.Log.e("PMShield", "Failed to start ShieldService", e)
                        }
                        android.util.Log.d("PMShield", "startShield: shield_active=true")
                        result.success(true)
                    }
                    "stopShield" -> {
                        Prefs.setShieldActive(this, false)
                        if (!Prefs.hasActiveParentRules(this)) {
                            stopService(Intent(this, ShieldService::class.java))
                        }
                        android.util.Log.d("PMShield", "stopShield: shield_active=false (parentRules=${Prefs.hasActiveParentRules(this)})")
                        result.success(true)
                    }
                    "getUsageToday" -> {
                        val usage = Prefs.getUsageToday(this)
                        result.success(usage)
                    }
                    "setShieldDefaults" -> {
                        val delaySecs = call.argument<Number>("delaySeconds")?.toInt() ?: 10
                        val sessionMins = call.argument<Number>("sessionMinutes")?.toInt() ?: 5
                        Prefs.setDefaultDelaySeconds(this, delaySecs)
                        Prefs.setDefaultSessionMinutes(this, sessionMins)
                        result.success(true)
                    }
                    "setFocusGuardWindow" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val start = call.argument<String>("start") ?: "17:00"
                        val end = call.argument<String>("end") ?: "20:00"
                        Prefs.setFocusGuardWindow(this, enabled, start, end)
                        result.success(true)
                    }
                    "getShieldDiagnostics" -> {
                        result.success(
                            mapOf(
                                "nativeShieldActive" to Prefs.isLocalShieldActive(this),
                                "nativeParentRulesActive" to Prefs.hasActiveParentRules(this),
                                "hasUsageAccess" to hasUsageAccess(),
                                "hasOverlay" to hasOverlayPermission(),
                                "hasAccessibility" to hasAccessibilityPermission(),
                                "hasNotifications" to hasNotificationPermission(),
                                "batteryExempt" to isBatteryOptimizationIgnored(),
                                "hardBlockedCount" to Prefs.getLocalBlockedApps(this).size,
                                "limitsCount" to Prefs.getLimitsCount(this),
                                "nativeBlockedAttempts" to Prefs.getBlockedAttempts(this),
                                "nativeBlockedDate" to Prefs.getUsageDate(this),
                                "lastBlockDebug" to Prefs.getLastBlockDebug(this),
                            )
                        )
                    }
                    "consumePendingNavigation" -> {
                        val tab = pendingOpenTab
                        val pkg = pendingUnlockPackage
                        pendingOpenTab = null
                        if (tab != null) {
                            result.success(
                                mapOf(
                                    "tab" to tab,
                                    "package" to (pkg ?: ""),
                                    "appName" to resolveAppName(pkg ?: ""),
                                )
                            )
                        } else {
                            result.success(null)
                        }
                    }
                    "grantTaskUnlockForHabit" -> {
                        val pkg = call.argument<String>("package") ?: ""
                        val habitId = call.argument<String>("habitId") ?: ""
                        val granted = if (pkg.isNotEmpty() && habitId.isNotEmpty()) {
                            Prefs.grantTaskUnlockForHabit(this, pkg, habitId)
                        } else {
                            false
                        }
                        if (granted && pkg == pendingUnlockPackage) {
                            pendingUnlockPackage = null
                        }
                        result.success(granted)
                    }
                    else -> result.notImplemented()
                }
            }

        voiceChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VOICE_CHANNEL)
        voiceChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "listen" -> {
                    if (pendingVoiceResult != null) {
                        result.error("busy", "Voice listener is already active.", null)
                        return@setMethodCallHandler
                    }
                    val locale = call.argument<String>("locale")?.takeIf { it.isNotBlank() } ?: "en-IN"
                    pendingVoiceLocale = locale
                    pendingVoiceResult = result
                    lastPartialTranscript = ""
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
                        == PackageManager.PERMISSION_GRANTED
                    ) {
                        launchSpeechRecognizer()
                    } else {
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.RECORD_AUDIO),
                            REQ_RECORD_AUDIO
                        )
                    }
                }
                "stop" -> {
                    runOnUiThread {
                        try {
                            speechRecognizer?.stopListening()
                        } catch (_: Exception) {
                        }
                    }
                    result.success(true)
                }
                "cancel" -> {
                    runOnUiThread {
                        destroySpeechRecognizer()
                        val res = pendingVoiceResult
                        pendingVoiceResult = null
                        lastPartialTranscript = ""
                        res?.error("cancelled", "Listening cancelled.", null)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canAuthenticate" -> result.success(canAuthenticateDevice())
                    "authenticate" -> {
                        if (pendingSecurityResult != null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val reason = call.argument<String>("reason")?.takeIf { it.isNotBlank() }
                            ?: "Unlock PeakMomentum"
                        authenticateDevice(reason, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun canAuthenticateDevice(): Boolean {
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bm = getSystemService(BiometricManager::class.java)
            if (bm != null) {
                val status = bm.canAuthenticate(
                    BiometricManager.Authenticators.BIOMETRIC_WEAK or
                        BiometricManager.Authenticators.DEVICE_CREDENTIAL
                )
                if (status == BiometricManager.BIOMETRIC_SUCCESS) return true
            }
        }
        return km?.isDeviceSecure == true
    }

    private fun authenticateDevice(reason: String, result: MethodChannel.Result) {
        if (!canAuthenticateDevice()) {
            result.success(false)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            pendingSecurityResult = result
            try {
                val builder = BiometricPrompt.Builder(this)
                    .setTitle("PeakMomentum")
                    .setSubtitle(reason)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    builder.setAllowedAuthenticators(
                        BiometricManager.Authenticators.BIOMETRIC_WEAK or
                            BiometricManager.Authenticators.DEVICE_CREDENTIAL
                    )
                } else {
                    @Suppress("DEPRECATION")
                    builder.setDeviceCredentialAllowed(true)
                }
                val prompt = builder.build()
                prompt.authenticate(
                    CancellationSignal(),
                    ContextCompat.getMainExecutor(this),
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult?) {
                            val res = pendingSecurityResult
                            pendingSecurityResult = null
                            res?.success(true)
                        }

                        override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                            val res = pendingSecurityResult
                            pendingSecurityResult = null
                            res?.success(false)
                        }
                    }
                )
            } catch (_: Exception) {
                val res = pendingSecurityResult
                pendingSecurityResult = null
                res?.success(false)
            }
            return
        }

        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        @Suppress("DEPRECATION")
        val intent = km?.createConfirmDeviceCredentialIntent("PeakMomentum", reason)
        if (intent == null) {
            result.success(false)
            return
        }
        pendingSecurityResult = result
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_DEVICE_CREDENTIAL)
        } catch (_: Exception) {
            val res = pendingSecurityResult
            pendingSecurityResult = null
            res?.success(false)
        }
    }

    private fun emitVoiceEvent(payload: Map<String, Any?>) {
        runOnUiThread {
            voiceChannel?.invokeMethod("onVoiceEvent", payload)
        }
    }

    private fun destroySpeechRecognizer() {
        val sr = speechRecognizer
        speechRecognizer = null
        if (sr != null) {
            try {
                sr.cancel()
            } catch (_: Exception) {
            }
            try {
                sr.destroy()
            } catch (_: Exception) {
            }
        }
    }

    private fun launchSpeechRecognizer() {
        runOnUiThread {
            if (!SpeechRecognizer.isRecognitionAvailable(this)) {
                val res = pendingVoiceResult
                pendingVoiceResult = null
                res?.error("unavailable", "Speech recognition is not available on this device.", null)
                return@runOnUiThread
            }

            destroySpeechRecognizer()
            lastPartialTranscript = ""

            val recognizer = SpeechRecognizer.createSpeechRecognizer(this)
            speechRecognizer = recognizer
            recognizer.setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) {
                    emitVoiceEvent(mapOf("type" to "ready"))
                }

                override fun onBeginningOfSpeech() {
                    emitVoiceEvent(mapOf("type" to "speaking"))
                }

                override fun onRmsChanged(rmsdB: Float) {
                    emitVoiceEvent(mapOf("type" to "rms", "value" to rmsdB.toDouble()))
                }

                override fun onBufferReceived(buffer: ByteArray?) {}

                override fun onEndOfSpeech() {
                    emitVoiceEvent(mapOf("type" to "end"))
                }

                override fun onError(error: Int) {
                    val res = pendingVoiceResult
                    pendingVoiceResult = null
                    val partial = lastPartialTranscript.trim()
                    lastPartialTranscript = ""
                    destroySpeechRecognizer()
                    if (res == null) return
                    // If we already captured partial speech and the recognizer only timed out
                    // or reported no final match, still deliver the partial transcript.
                    if (partial.isNotEmpty() &&
                        (error == SpeechRecognizer.ERROR_NO_MATCH ||
                            error == SpeechRecognizer.ERROR_SPEECH_TIMEOUT)
                    ) {
                        res.success(partial)
                        return
                    }
                    when (error) {
                        SpeechRecognizer.ERROR_NO_MATCH,
                        SpeechRecognizer.ERROR_SPEECH_TIMEOUT ->
                            res.error("no_match", "Didn't catch that. Tap mic and try again.", null)
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS ->
                            res.error("permission_denied", "Microphone permission denied.", null)
                        SpeechRecognizer.ERROR_NETWORK,
                        SpeechRecognizer.ERROR_NETWORK_TIMEOUT ->
                            res.error("network", "No internet connection for voice recognition.", null)
                        else ->
                            res.error("speech_error", "Could not recognize speech. Please try again.", null)
                    }
                }

                override fun onResults(results: Bundle?) {
                    val res = pendingVoiceResult
                    pendingVoiceResult = null
                    val matches = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val finalText = matches?.firstOrNull()?.trim()
                        ?.takeIf { it.isNotEmpty() }
                        ?: lastPartialTranscript.trim()
                    lastPartialTranscript = ""
                    destroySpeechRecognizer()
                    res?.success(finalText)
                }

                override fun onPartialResults(partialResults: Bundle?) {
                    val matches = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                    val partial = matches?.firstOrNull()?.trim().orEmpty()
                    if (partial.isNotEmpty()) {
                        lastPartialTranscript = partial
                        emitVoiceEvent(mapOf("type" to "partial", "text" to partial))
                    }
                }

                override fun onEvent(eventType: Int, params: Bundle?) {}
            })

            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, pendingVoiceLocale)
                putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                putExtra(RecognizerIntent.EXTRA_CALLING_PACKAGE, packageName)
            }

            try {
                recognizer.startListening(intent)
            } catch (_: Exception) {
                destroySpeechRecognizer()
                val res = pendingVoiceResult
                pendingVoiceResult = null
                res?.error("unavailable", "Speech recognition is not available on this device.", null)
            }
        }
    }

    override fun onDestroy() {
        destroySpeechRecognizer()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_RECORD_AUDIO) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) {
                launchSpeechRecognizer()
            } else {
                val res = pendingVoiceResult
                pendingVoiceResult = null
                res?.error("permission_denied", "Microphone permission denied.", null)
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_SPEECH_RECOGNITION) {
            val res = pendingVoiceResult
            pendingVoiceResult = null
            if (resultCode == RESULT_OK && data != null) {
                val matches = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                res?.success(matches?.firstOrNull() ?: "")
            } else {
                res?.error("cancelled", "Voice input cancelled.", null)
            }
        } else if (requestCode == REQ_DEVICE_CREDENTIAL) {
            val res = pendingSecurityResult
            pendingSecurityResult = null
            res?.success(resultCode == RESULT_OK)
        }
    }

    private fun hasUsageAccess(): Boolean {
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

    private fun hasOverlayPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
    }

    private fun hasNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            NotificationManagerCompat.from(this).areNotificationsEnabled()
        }
    }

    private fun isBatteryOptimizationIgnored(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun hasAccessibilityPermission(): Boolean {
        return try {
            val enabled = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            val target = "$packageName/${ShieldAccessibilityService::class.java.name}"
            val shortTarget = "$packageName/.ShieldAccessibilityService"
            enabled.split(':').any {
                it.equals(target, ignoreCase = true) ||
                    it.equals(shortTarget, ignoreCase = true)
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun openAccessibilitySettings() {
        try {
            startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            })
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_SETTINGS).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            })
        }
    }

    private fun openUsageSettings() {
        try {
            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            startActivity(intent)
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            })
        }
    }

    private fun openOverlaySettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:$packageName")
                ).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(intent)
            } catch (_: Exception) {
                startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                })
            }
        }
    }

    private fun openNotificationSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                2001
            )
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            startActivity(intent)
        }
    }

    private fun requestBatteryExemption() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:$packageName")
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(intent)
            } catch (_: Exception) {
                startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                })
            }
        }
    }

    private fun loadInstalledApps(): List<Map<String, String>> {
        val mainIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveList = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                mainIntent,
                PackageManager.ResolveInfoFlags.of(0L)
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(mainIntent, 0)
        }

        val seen = mutableSetOf<String>()
        val result = mutableListOf<Map<String, String>>()

        for (ri in resolveList) {
            val pkg = ri.activityInfo?.packageName ?: continue
            if (pkg == packageName || !seen.add(pkg)) continue
            val name = ri.loadLabel(packageManager)?.toString() ?: pkg
            val iconBase64 = drawableToBase64(ri.loadIcon(packageManager))
            result.add(
                mapOf(
                    "name" to name,
                    "package" to pkg,
                    "icon" to iconBase64
                )
            )
        }
        return result.sortedBy { it["name"]?.lowercase() ?: "" }
    }

    private fun drawableToBase64(drawable: Drawable): String {
        return try {
            val size = 64
            val bitmap = if (drawable is BitmapDrawable && drawable.bitmap != null) {
                Bitmap.createScaledBitmap(drawable.bitmap, size, size, true)
            } else {
                val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bmp)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bmp
            }
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 80, out)
            Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
        } catch (_: Exception) {
            ""
        }
    }

    private fun computeUsageSummary(dateMillis: Long): Map<String, Any> {
        val cal = Calendar.getInstance().apply {
            timeInMillis = dateMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dayStart = cal.timeInMillis
        val now = System.currentTimeMillis()
        val dayEnd = minOf(dayStart + 24L * 60L * 60L * 1000L, now)

        val emptyHourly = List(24) { 0 }
        val emptyCats = mapOf(
            "social" to 0,
            "video" to 0,
            "game" to 0,
            "audio" to 0,
            "productivity" to 0,
            "other" to 0
        )

        if (!hasUsageAccess() || dayEnd <= dayStart) {
            return mapOf(
                "totalScreenMinutes" to 0,
                "pickups" to 0,
                "hourly" to emptyHourly,
                "lateNightMinutes" to 0,
                "categories" to emptyCats,
                "apps" to emptyList<Map<String, Any>>()
            )
        }

        val usm = getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return mapOf(
                "totalScreenMinutes" to 0,
                "pickups" to 0,
                "hourly" to emptyHourly,
                "lateNightMinutes" to 0,
                "categories" to emptyCats,
                "apps" to emptyList<Map<String, Any>>()
            )

        val launcherPkgs = resolveLauncherPackages()
        fun isIgnored(pkg: String?): Boolean {
            if (pkg.isNullOrEmpty()) return true
            if (pkg == packageName || pkg == "com.android.systemui") return true
            return launcherPkgs.contains(pkg)
        }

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
        val screenInteractiveType = 15 // UsageEvents.Event.SCREEN_INTERACTIVE (API 28+)
        val screenNonInteractiveType = 16 // UsageEvents.Event.SCREEN_NON_INTERACTIVE (API 28+)
        val keyguardHiddenType = 18 // UsageEvents.Event.KEYGUARD_HIDDEN (API 28+)
        val activityStoppedType = 23 // UsageEvents.Event.ACTIVITY_STOPPED (API 29+)

        val pkgMs = mutableMapOf<String, Long>()
        val pkgOpens = mutableMapOf<String, Int>()
        val lastPausedTime = mutableMapOf<String, Long>()
        val hourlyMs = LongArray(24)
        var lateNightMs = 0L
        var interactiveCount = 0
        var unlockCount = 0
        var lastInteractiveTs = 0L
        var lastUnlockTs = 0L

        var activePkg: String? = null
        var activeClass: String? = null
        var activeStart = 0L

        val hourCal = Calendar.getInstance()
        fun addInterval(pkg: String, rawStart: Long, rawEnd: Long) {
            val s = maxOf(rawStart, dayStart)
            val e = minOf(rawEnd, dayEnd)
            if (e <= s) return
            pkgMs[pkg] = (pkgMs[pkg] ?: 0L) + (e - s)

            var cursor = s
            while (cursor < e) {
                hourCal.timeInMillis = cursor
                val hour = hourCal.get(Calendar.HOUR_OF_DAY)
                hourCal.set(Calendar.MINUTE, 0)
                hourCal.set(Calendar.SECOND, 0)
                hourCal.set(Calendar.MILLISECOND, 0)
                hourCal.add(Calendar.HOUR_OF_DAY, 1)
                val nextHourStart = minOf(hourCal.timeInMillis, e)
                val slice = nextHourStart - cursor
                if (slice > 0 && hour in 0..23) {
                    hourlyMs[hour] += slice
                    if (hour in 0..4) {
                        lateNightMs += slice
                    }
                }
                cursor = nextHourStart
            }
        }

        val events = usm.queryEvents(dayStart, dayEnd)
        val event = UsageEvents.Event()
        while (events != null && events.hasNextEvent()) {
            events.getNextEvent(event)
            val ts = event.timeStamp
            when (event.eventType) {
                screenInteractiveType -> {
                    if (ts >= dayStart && ts - lastInteractiveTs >= 3000L) {
                        interactiveCount++
                        lastInteractiveTs = ts
                    }
                }
                screenNonInteractiveType -> {
                    if (activePkg != null) {
                        addInterval(activePkg!!, activeStart, ts)
                        lastPausedTime[activePkg!!] = ts
                        activePkg = null
                        activeClass = null
                    }
                }
                keyguardHiddenType -> {
                    if (ts >= dayStart && ts - lastUnlockTs >= 3000L) {
                        unlockCount++
                        lastUnlockTs = ts
                    }
                }
                resumeType -> {
                    val pkg = event.packageName
                    if (isIgnored(pkg)) {
                        if (activePkg != null) {
                            addInterval(activePkg!!, activeStart, ts)
                            lastPausedTime[activePkg!!] = ts
                            activePkg = null
                            activeClass = null
                        }
                    } else {
                        if (activePkg != null && activePkg != pkg) {
                            addInterval(activePkg!!, activeStart, ts)
                            lastPausedTime[activePkg!!] = ts
                        }
                        if (activePkg != pkg) {
                            val lastPaused = lastPausedTime[pkg] ?: 0L
                            if (lastPaused == 0L || (ts - lastPaused) >= 30_000L) {
                                pkgOpens[pkg] = (pkgOpens[pkg] ?: 0) + 1
                            }
                            activePkg = pkg
                            activeStart = maxOf(ts, dayStart)
                        }
                        activeClass = event.className
                    }
                }
                pauseType, activityStoppedType -> {
                    val pkg = event.packageName
                    val cls = event.className
                    val matchesActiveClass = activeClass == null || cls == null || cls == activeClass
                    if (pkg != null && activePkg == pkg && matchesActiveClass) {
                        addInterval(pkg, activeStart, ts)
                        lastPausedTime[pkg] = ts
                        activePkg = null
                        activeClass = null
                    }
                }
            }
        }

        if (activePkg != null) {
            addInterval(activePkg!!, activeStart, dayEnd)
        }

        val catMs = mutableMapOf(
            "social" to 0L,
            "video" to 0L,
            "game" to 0L,
            "audio" to 0L,
            "productivity" to 0L,
            "other" to 0L
        )
        val appEntries = mutableListOf<Map<String, Any>>()
        var totalMs = 0L

        for ((pkg, ms) in pkgMs) {
            totalMs += ms
            val cat = resolveAppCategory(pkg)
            catMs[cat] = (catMs[cat] ?: 0L) + ms
            val mins = (ms / 60_000L).toInt()
            val opens = pkgOpens[pkg] ?: 0
            if (mins > 0 || opens > 0) {
                appEntries.add(
                    mapOf(
                        "package" to pkg,
                        "label" to resolveAppLabel(pkg),
                        "minutes" to mins,
                        "opens" to opens,
                        "category" to cat,
                        "_ms" to ms
                    )
                )
            }
        }

        val topApps = appEntries
            .sortedByDescending { (it["_ms"] as? Long) ?: 0L }
            .take(15)
            .map { entry ->
                mapOf(
                    "package" to entry["package"]!!,
                    "label" to entry["label"]!!,
                    "minutes" to entry["minutes"]!!,
                    "opens" to entry["opens"]!!,
                    "category" to entry["category"]!!
                )
            }

        val pickups = if (unlockCount > 0) unlockCount else interactiveCount
        val hourlyMins = hourlyMs.map { (it / 60_000L).toInt() }
        val categories = catMs.mapValues { (_, v) -> (v / 60_000L).toInt() }

        return mapOf(
            "totalScreenMinutes" to (totalMs / 60_000L).toInt(),
            "pickups" to pickups,
            "hourly" to hourlyMins,
            "lateNightMinutes" to (lateNightMs / 60_000L).toInt(),
            "categories" to categories,
            "apps" to topApps
        )
    }

    private fun resolveLauncherPackages(): Set<String> {
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val list = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.queryIntentActivities(
                homeIntent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong())
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.queryIntentActivities(homeIntent, PackageManager.MATCH_DEFAULT_ONLY)
        }
        return list.mapNotNull { it.activityInfo?.packageName }.toSet()
    }

    private fun resolveAppLabel(pkg: String): String {
        return try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg
        }
    }

    private fun resolveAppCategory(pkg: String): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return "other"
        return try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            when (info.category) {
                ApplicationInfo.CATEGORY_SOCIAL -> "social"
                ApplicationInfo.CATEGORY_VIDEO -> "video"
                ApplicationInfo.CATEGORY_GAME -> "game"
                ApplicationInfo.CATEGORY_AUDIO -> "audio"
                ApplicationInfo.CATEGORY_PRODUCTIVITY -> "productivity"
                else -> "other"
            }
        } catch (_: Exception) {
            "other"
        }
    }

    private fun resolveAppName(pkg: String): String {
        if (pkg.isEmpty()) return ""
        return try {
            val info = packageManager.getApplicationInfo(pkg, 0)
            packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg
        }
    }
}
