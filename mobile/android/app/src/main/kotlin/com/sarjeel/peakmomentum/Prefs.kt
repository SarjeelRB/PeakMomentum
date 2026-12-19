package com.sarjeel.peakmomentum

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class AppLimit(
    val dailyMinutes: Int,
    val maxOpens: Int,
    val delaySeconds: Int = 10,
    val breathingEnabled: Boolean = true
)

object Prefs {
    private const val PREFS_NAME = "pm_shield_prefs"
    private const val KEY_SHIELD_ACTIVE = "shield_active"
    private const val KEY_BLOCKED_APPS = "blocked_apps"
    private const val KEY_LIMITS = "app_limits"
    private const val KEY_USAGE_DATE = "usage_date"
    private const val KEY_USAGE_MS = "usage_ms"
    private const val KEY_OPEN_COUNTS = "open_counts"
    private const val KEY_TEMP_ALLOW = "temp_allow_until"
    private const val KEY_BLOCKED_ATTEMPTS = "blocked_attempts"

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun todayString(): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    @Synchronized
    fun ensureToday(context: Context) {
        val p = prefs(context)
        val today = todayString()
        if (p.getString(KEY_USAGE_DATE, "") != today) {
            p.edit()
                .putString(KEY_USAGE_DATE, today)
                .putString(KEY_USAGE_MS, "{}")
                .putString(KEY_OPEN_COUNTS, "{}")
                .putString(KEY_TEMP_ALLOW, "{}")
                .putInt(KEY_BLOCKED_ATTEMPTS, 0)
                .apply()
        }
    }

    fun isShieldActive(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SHIELD_ACTIVE, false)

    fun setShieldActive(context: Context, active: Boolean) {
        prefs(context).edit().putBoolean(KEY_SHIELD_ACTIVE, active).apply()
    }

    fun getBlockedApps(context: Context): Set<String> {
        val raw = prefs(context).getString(KEY_BLOCKED_APPS, "[]") ?: "[]"
        return try {
            val arr = JSONArray(raw)
            val set = mutableSetOf<String>()
            for (i in 0 until arr.length()) {
                val pkg = arr.optString(i)
                if (pkg.isNotEmpty()) set.add(pkg)
            }
            set
        } catch (_: Exception) {
            emptySet()
        }
    }

    fun setBlockedApps(context: Context, packages: List<String>) {
        val arr = JSONArray()
        packages.forEach { arr.put(it) }
        prefs(context).edit().putString(KEY_BLOCKED_APPS, arr.toString()).apply()
    }

    fun setLimits(context: Context, limits: Map<String, Map<String, Any?>>) {
        val root = JSONObject()
        for ((pkg, cfg) in limits) {
            val obj = JSONObject()
            obj.put("dailyMinutes", (cfg["dailyMinutes"] as? Number)?.toInt() ?: 30)
            obj.put("maxOpens", (cfg["maxOpens"] as? Number)?.toInt() ?: 5)
            obj.put("delaySeconds", (cfg["delaySeconds"] as? Number)?.toInt() ?: 10)
            obj.put("breathingEnabled", cfg["breathingEnabled"] as? Boolean ?: true)
            root.put(pkg, obj)
        }
        prefs(context).edit().putString(KEY_LIMITS, root.toString()).apply()
    }

    fun getLimit(context: Context, pkg: String): AppLimit? {
        val raw = prefs(context).getString(KEY_LIMITS, "{}") ?: "{}"
        return try {
            val root = JSONObject(raw)
            if (!root.has(pkg)) return null
            val obj = root.getJSONObject(pkg)
            AppLimit(
                dailyMinutes = obj.optInt("dailyMinutes", 30),
                maxOpens = obj.optInt("maxOpens", 5),
                delaySeconds = obj.optInt("delaySeconds", 10),
                breathingEnabled = obj.optBoolean("breathingEnabled", true)
            )
        } catch (_: Exception) {
            null
        }
    }

    @Synchronized
    fun addUsageMs(context: Context, pkg: String, deltaMs: Long) {
        if (deltaMs <= 0) return
        ensureToday(context)
        val p = prefs(context)
        val obj = try {
            JSONObject(p.getString(KEY_USAGE_MS, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val prev = obj.optLong(pkg, 0L)
        obj.put(pkg, prev + deltaMs)
        p.edit().putString(KEY_USAGE_MS, obj.toString()).apply()
    }

    @Synchronized
    fun incrementOpenCount(context: Context, pkg: String): Int {
        ensureToday(context)
        val p = prefs(context)
        val obj = try {
            JSONObject(p.getString(KEY_OPEN_COUNTS, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val next = obj.optInt(pkg, 0) + 1
        obj.put(pkg, next)
        p.edit().putString(KEY_OPEN_COUNTS, obj.toString()).apply()
        return next
    }

    @Synchronized
    fun getUsageToday(context: Context): Map<String, Map<String, Int>> {
        ensureToday(context)
        val p = prefs(context)
        val usageObj = try {
            JSONObject(p.getString(KEY_USAGE_MS, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val opensObj = try {
            JSONObject(p.getString(KEY_OPEN_COUNTS, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val keys = mutableSetOf<String>()
        usageObj.keys().forEach { keys.add(it) }
        opensObj.keys().forEach { keys.add(it) }

        val result = mutableMapOf<String, Map<String, Int>>()
        for (pkg in keys) {
            val ms = usageObj.optLong(pkg, 0L)
            val opens = opensObj.optInt(pkg, 0)
            result[pkg] = mapOf(
                "usageMinutes" to (ms / 60000L).toInt(),
                "usageSeconds" to (ms / 1000L).toInt(),
                "openCount" to opens
            )
        }
        return result
    }

    @Synchronized
    fun incrementBlockedAttempts(context: Context): Int {
        ensureToday(context)
        val p = prefs(context)
        val next = p.getInt(KEY_BLOCKED_ATTEMPTS, 0) + 1
        p.edit().putInt(KEY_BLOCKED_ATTEMPTS, next).apply()
        return next
    }

    fun getBlockedAttempts(context: Context): Int {
        ensureToday(context)
        return prefs(context).getInt(KEY_BLOCKED_ATTEMPTS, 0)
    }

    @Synchronized
    fun setTempAllow(context: Context, pkg: String, durationMs: Long) {
        ensureToday(context)
        val p = prefs(context)
        val obj = try {
            JSONObject(p.getString(KEY_TEMP_ALLOW, "{}") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        obj.put(pkg, System.currentTimeMillis() + durationMs)
        p.edit().putString(KEY_TEMP_ALLOW, obj.toString()).apply()
    }

    @Synchronized
    fun isTempAllowed(context: Context, pkg: String): Boolean {
        ensureToday(context)
        val p = prefs(context)
        val obj = try {
            JSONObject(p.getString(KEY_TEMP_ALLOW, "{}") ?: "{}")
        } catch (_: Exception) {
            return false
        }
        val until = obj.optLong(pkg, 0L)
        return until > System.currentTimeMillis()
    }
}
