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
    private const val KEY_PARENT_SOURCES = "parent_limit_sources"
    private const val KEY_STUDY_SCHEDULES = "parent_study_schedules"
    private const val KEY_TASK_UNLOCKS_COUNT = "task_unlocks_today"
    private const val KEY_REWARDED_HABIT_IDS = "rewarded_habit_ids_today"
    private const val KEY_DEFAULT_DELAY_SECS = "default_delay_seconds"
    private const val KEY_DEFAULT_SESSION_MINS = "default_session_minutes"
    private const val KEY_FOCUS_GUARD_ENABLED = "focus_guard_enabled"
    private const val KEY_FOCUS_GUARD_START = "focus_guard_start"
    private const val KEY_FOCUS_GUARD_END = "focus_guard_end"
    private const val KEY_TIMED_BLOCKS = "timed_block_until"
    private const val FLUTTER_PREFS_NAME = "FlutterSharedPreferences"
    private const val FLUTTER_HABITS_KEY = "flutter.pm_habits"
    private const val FLUTTER_HABITS_DIRTY_KEY = "flutter.pm_habits_dirty_from_native"
    private const val FLUTTER_PARENT_HAS_RULES_KEY = "flutter.pm_parent_has_rules"
    private const val FLUTTER_PARENT_BLOCKED_APPS_KEY = "flutter.pm_parent_blocked_apps"
    private const val FLUTTER_PARENT_LIMITS_KEY = "flutter.pm_parent_limits"
    private const val FLUTTER_PARENT_SOURCES_KEY = "flutter.pm_parent_sources"
    private const val FLUTTER_PARENT_STUDY_KEY = "flutter.pm_parent_study_schedules"

    const val MAX_TASK_UNLOCKS_PER_DAY = 3
    const val TASK_UNLOCK_MS = 10 * 60 * 1000L
    const val MIN_TIMED_BLOCK_MS = 30 * 60 * 1000L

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
                // Whole-day local blocks expire at midnight (next day start).
                // KEY_TIMED_BLOCKS are intentionally kept so 30m/custom blocks
                // started before midnight finish their full duration.
                .putString(KEY_BLOCKED_APPS, "[]")
                .putInt(KEY_BLOCKED_ATTEMPTS, 0)
                .putInt(KEY_TASK_UNLOCKS_COUNT, 0)
                .putString(KEY_REWARDED_HABIT_IDS, "[]")
                .apply()
        }
    }

    private fun flutterPrefs(context: Context) =
        context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)

    @Volatile
    private var cachedParentBlockedRaw: String? = null
    @Volatile
    private var cachedParentBlockedSet: Set<String> = emptySet()

    private fun getParentBlockedApps(context: Context): Set<String> {
        val raw = flutterPrefs(context).getString(FLUTTER_PARENT_BLOCKED_APPS_KEY, "[]") ?: "[]"
        if (raw == cachedParentBlockedRaw) return cachedParentBlockedSet
        val parsed = try {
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
        cachedParentBlockedRaw = raw
        cachedParentBlockedSet = parsed
        return parsed
    }

    fun hasActiveParentRules(context: Context): Boolean =
        flutterPrefs(context).getBoolean(FLUTTER_PARENT_HAS_RULES_KEY, false)

    /** True ONLY when the user's own Control Apps main switch is enabled. */
    fun isLocalShieldActive(context: Context): Boolean =
        prefs(context).getBoolean(KEY_SHIELD_ACTIVE, false)

    /** True when either the local Control Apps switch OR parent Family Link rules are active. */
    fun isShieldActive(context: Context): Boolean =
        isLocalShieldActive(context) || hasActiveParentRules(context)

    fun setShieldActive(context: Context, active: Boolean) {
        prefs(context).edit().putBoolean(KEY_SHIELD_ACTIVE, active).apply()
    }

    fun getLocalBlockedApps(context: Context): Set<String> {
        ensureToday(context)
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

    /**
     * Effective blocked apps currently enforced:
     * - Parent-enforced blocks apply whenever Family Link limits are allowed/active.
     * - Local Control Apps blocks apply ONLY when the user's Control Apps switch is ON.
     */
    fun getBlockedApps(context: Context): Set<String> {
        val parent = getParentBlockedApps(context)
        if (!isLocalShieldActive(context)) return parent
        val local = getLocalBlockedApps(context)
        return if (parent.isEmpty()) local else local + parent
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

    fun getParentLimit(context: Context, pkg: String): AppLimit? {
        val parentRaw = flutterPrefs(context).getString(FLUTTER_PARENT_LIMITS_KEY, "{}") ?: "{}"
        return try {
            val pRoot = JSONObject(parentRaw)
            if (!pRoot.has(pkg)) return null
            val obj = pRoot.getJSONObject(pkg)
            AppLimit(
                dailyMinutes = obj.optInt("dailyMinutes", 30),
                maxOpens = obj.optInt("maxOpens", 5),
                delaySeconds = obj.optInt("delaySeconds", 0),
                breathingEnabled = obj.optBoolean("breathingEnabled", false)
            )
        } catch (_: Exception) {
            null
        }
    }

    fun getLocalLimit(context: Context, pkg: String): AppLimit? {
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

    /**
     * Effective limit currently enforced:
     * - Parent-enforced rules always take precedence when active.
     * - Local Control Apps limits apply ONLY when the user's Control Apps switch is ON.
     */
    fun getLimit(context: Context, pkg: String): AppLimit? {
        getParentLimit(context, pkg)?.let { return it }
        if (!isLocalShieldActive(context)) return null
        return getLocalLimit(context, pkg)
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

    @Volatile
    private var lastBlockTriggerMs: Long = 0L

    @Synchronized
    fun tryAcquireBlockSlot(context: Context, cooldownMs: Long = 1500L): Boolean {
        val now = System.currentTimeMillis()
        if (now - lastBlockTriggerMs <= cooldownMs) return false
        lastBlockTriggerMs = now
        return true
    }

    @Synchronized
    fun releaseBlockSlot() {
        lastBlockTriggerMs = 0L
    }

    fun getLimitsCount(context: Context): Int {
        val raw = prefs(context).getString(KEY_LIMITS, "{}") ?: "{}"
        return try {
            JSONObject(raw).length()
        } catch (_: Exception) {
            0
        }
    }

    fun getUsageDate(context: Context): String {
        ensureToday(context)
        return prefs(context).getString(KEY_USAGE_DATE, todayString()) ?: todayString()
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

    fun setParentSources(context: Context, sources: Map<String, String>) {
        val obj = JSONObject()
        for ((pkg, parentName) in sources) {
            if (pkg.isNotEmpty() && parentName.isNotEmpty()) {
                obj.put(pkg, parentName)
            }
        }
        prefs(context).edit().putString(KEY_PARENT_SOURCES, obj.toString()).apply()
    }

    fun getParentSource(context: Context, pkg: String): String? {
        val parentRaw = flutterPrefs(context).getString(FLUTTER_PARENT_SOURCES_KEY, "{}") ?: "{}"
        try {
            val pObj = JSONObject(parentRaw)
            val pv = pObj.optString(pkg, "")
            if (pv.isNotEmpty()) return pv
        } catch (_: Exception) {
        }

        val raw = prefs(context).getString(KEY_PARENT_SOURCES, "{}") ?: "{}"
        return try {
            val obj = JSONObject(raw)
            val v = obj.optString(pkg, "")
            if (v.isEmpty()) null else v
        } catch (_: Exception) {
            null
        }
    }

    fun setStudySchedules(context: Context, schedules: List<Map<String, Any?>>) {
        val arr = JSONArray()
        for (s in schedules) {
            val obj = JSONObject()
            obj.put("parentName", s["parentName"]?.toString() ?: "")
            obj.put("enabled", s["enabled"] == true)
            obj.put("start", s["start"]?.toString() ?: "18:00")
            obj.put("end", s["end"]?.toString() ?: "21:00")
            val pkgs = JSONArray()
            val rawPkgs = s["blockedPackages"] as? List<*> ?: emptyList<Any>()
            for (p in rawPkgs) {
                val ps = p?.toString() ?: ""
                if (ps.isNotEmpty()) pkgs.put(ps)
            }
            obj.put("blockedPackages", pkgs)
            arr.put(obj)
        }
        prefs(context).edit().putString(KEY_STUDY_SCHEDULES, arr.toString()).apply()
    }

    private fun findActiveStudyParent(rawJson: String, pkg: String): String? {
        return try {
            val arr = JSONArray(rawJson)
            val cal = java.util.Calendar.getInstance()
            val nowMins = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 +
                cal.get(java.util.Calendar.MINUTE)
            for (i in 0 until arr.length()) {
                val obj = arr.getJSONObject(i)
                if (!obj.optBoolean("enabled", false)) continue
                val pkgs = obj.optJSONArray("blockedPackages") ?: continue
                var contains = false
                for (j in 0 until pkgs.length()) {
                    if (pkgs.optString(j) == pkg) {
                        contains = true
                        break
                    }
                }
                if (!contains) continue
                val startMins = parseHHmm(obj.optString("start", "18:00"))
                val endMins = parseHHmm(obj.optString("end", "21:00"))
                val inWindow = if (startMins <= endMins) {
                    nowMins in startMins until endMins
                } else {
                    nowMins >= startMins || nowMins < endMins
                }
                if (inWindow) {
                    val parentName = obj.optString("parentName", "")
                    return if (parentName.isNotEmpty()) parentName else "Parent"
                }
            }
            null
        } catch (_: Exception) {
            null
        }
    }

    fun getActiveStudyParentForPackage(context: Context, pkg: String): String? {
        val parentRaw = flutterPrefs(context).getString(FLUTTER_PARENT_STUDY_KEY, "[]") ?: "[]"
        findActiveStudyParent(parentRaw, pkg)?.let { return it }
        val localRaw = prefs(context).getString(KEY_STUDY_SCHEDULES, "[]") ?: "[]"
        return findActiveStudyParent(localRaw, pkg)
    }

    private fun parseHHmm(hhmm: String): Int {
        val parts = hhmm.split(":")
        val h = parts.getOrNull(0)?.toIntOrNull()?.coerceIn(0, 23) ?: 18
        val m = parts.getOrNull(1)?.toIntOrNull()?.coerceIn(0, 59) ?: 0
        return h * 60 + m
    }

    data class PendingHabitItem(
        val id: String,
        val name: String,
        val emoji: String
    )

    @Synchronized
    fun setTimedBlocks(context: Context, blocks: Map<String, Long>) {
        val now = System.currentTimeMillis()
        val obj = JSONObject()
        for ((pkg, untilMs) in blocks) {
            if (pkg.isNotEmpty() && untilMs > now) {
                obj.put(pkg, untilMs)
            }
        }
        prefs(context).edit().putString(KEY_TIMED_BLOCKS, obj.toString()).apply()
    }

    @Synchronized
    fun getTimedBlockRemainingMs(context: Context, pkg: String): Long {
        if (pkg.isEmpty() || !isLocalShieldActive(context)) return 0L
        val raw = prefs(context).getString(KEY_TIMED_BLOCKS, "{}") ?: "{}"
        val obj = try {
            JSONObject(raw)
        } catch (_: Exception) {
            return 0L
        }
        val until = obj.optLong(pkg, 0L)
        if (until <= 0L) return 0L
        val remaining = until - System.currentTimeMillis()
        if (remaining <= 0L) {
            obj.remove(pkg)
            prefs(context).edit().putString(KEY_TIMED_BLOCKS, obj.toString()).apply()
            return 0L
        }
        return remaining
    }

    fun isTimedBlocked(context: Context, pkg: String): Boolean =
        getTimedBlockRemainingMs(context, pkg) > 0L

    fun formatRemainingTime(remainingMs: Long): String {
        val totalSecs = ((remainingMs.coerceAtLeast(0L)) + 999L) / 1000L
        val mins = totalSecs / 60L
        val secs = totalSecs % 60L
        return if (mins > 0L) {
            "${mins}m ${secs.toString().padStart(2, '0')}s"
        } else {
            "${secs}s"
        }
    }

    fun canBypassWithTask(context: Context, pkg: String): Boolean {
        if (pkg.isEmpty()) return false
        if (getBlockedApps(context).contains(pkg)) return false
        if (isTimedBlocked(context, pkg)) return false
        if (getParentSource(context, pkg) != null) return false
        if (getActiveStudyParentForPackage(context, pkg) != null) return false
        if (isFocusGuardActiveForPackage(context, pkg)) return false
        return true
    }

    @Synchronized
    fun getTaskUnlocksUsedToday(context: Context): Int {
        ensureToday(context)
        return prefs(context).getInt(KEY_TASK_UNLOCKS_COUNT, 0)
    }

    @Synchronized
    fun getRewardedHabitIdsToday(context: Context): Set<String> {
        ensureToday(context)
        val raw = prefs(context).getString(KEY_REWARDED_HABIT_IDS, "[]") ?: "[]"
        return try {
            val arr = JSONArray(raw)
            val set = mutableSetOf<String>()
            for (i in 0 until arr.length()) {
                val id = arr.optString(i)
                if (id.isNotEmpty()) set.add(id)
            }
            set
        } catch (_: Exception) {
            emptySet()
        }
    }

    @Synchronized
    fun getEligiblePendingHabits(context: Context): List<PendingHabitItem> {
        ensureToday(context)
        val rewarded = getRewardedHabitIdsToday(context)
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = flutterPrefs.getString(FLUTTER_HABITS_KEY, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            val out = mutableListOf<PendingHabitItem>()
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                if (obj.optBoolean("done", false)) continue
                val id = obj.opt("id")?.toString() ?: continue
                if (id.isEmpty() || rewarded.contains(id)) continue
                val name = obj.optString("name", "").trim()
                if (name.isEmpty()) continue
                val emoji = obj.optString("emoji", "⚡").ifEmpty { "⚡" }
                out.add(PendingHabitItem(id = id, name = name, emoji = emoji))
            }
            out
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    fun completePendingHabitAndUnlock(
        context: Context,
        pkg: String,
        habitId: String
    ): Boolean {
        ensureToday(context)
        if (!canBypassWithTask(context, pkg)) return false
        val used = getTaskUnlocksUsedToday(context)
        if (used >= MAX_TASK_UNLOCKS_PER_DAY) return false
        val rewarded = getRewardedHabitIdsToday(context)
        if (habitId.isEmpty() || rewarded.contains(habitId)) return false

        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS_NAME, Context.MODE_PRIVATE)
        val raw = flutterPrefs.getString(FLUTTER_HABITS_KEY, null) ?: return false
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            return false
        }

        var updated = false
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val id = obj.opt("id")?.toString() ?: continue
            if (id != habitId) continue
            if (obj.optBoolean("done", false)) return false
            obj.put("done", true)
            val target = obj.optDouble("target", 1.0)
            obj.put("progress", if (target > 0.0) target else 1.0)
            updated = true
            break
        }
        if (!updated) return false

        flutterPrefs.edit()
            .putString(FLUTTER_HABITS_KEY, arr.toString())
            .putBoolean(FLUTTER_HABITS_DIRTY_KEY, true)
            .apply()

        val nextRewarded = JSONArray()
        rewarded.forEach { nextRewarded.put(it) }
        nextRewarded.put(habitId)

        prefs(context).edit()
            .putInt(KEY_TASK_UNLOCKS_COUNT, used + 1)
            .putString(KEY_REWARDED_HABIT_IDS, nextRewarded.toString())
            .apply()

        setTempAllow(context, pkg, TASK_UNLOCK_MS)
        return true
    }

    /**
     * Grants a +10 min temporary unlock for [pkg] after the user already completed
     * [habitId] inside the real PeakMomentum Habits page. Enforces the exact same
     * strict-lock checks, daily cap, and per-habit deduplication.
     */
    @Synchronized
    fun grantTaskUnlockForHabit(
        context: Context,
        pkg: String,
        habitId: String
    ): Boolean {
        ensureToday(context)
        if (!canBypassWithTask(context, pkg)) return false
        val used = getTaskUnlocksUsedToday(context)
        if (used >= MAX_TASK_UNLOCKS_PER_DAY) return false
        val rewarded = getRewardedHabitIdsToday(context)
        if (habitId.isEmpty() || rewarded.contains(habitId)) return false

        val nextRewarded = JSONArray()
        rewarded.forEach { nextRewarded.put(it) }
        nextRewarded.put(habitId)

        prefs(context).edit()
            .putInt(KEY_TASK_UNLOCKS_COUNT, used + 1)
            .putString(KEY_REWARDED_HABIT_IDS, nextRewarded.toString())
            .apply()

        setTempAllow(context, pkg, TASK_UNLOCK_MS)
        return true
    }

    fun setDefaultDelaySeconds(context: Context, seconds: Int) {
        prefs(context).edit()
            .putInt(KEY_DEFAULT_DELAY_SECS, seconds.coerceIn(5, 120))
            .apply()
    }

    fun getDefaultDelaySeconds(context: Context): Int =
        prefs(context).getInt(KEY_DEFAULT_DELAY_SECS, 10).coerceIn(5, 120)

    fun setDefaultSessionMinutes(context: Context, minutes: Int) {
        prefs(context).edit()
            .putInt(KEY_DEFAULT_SESSION_MINS, minutes.coerceIn(1, 60))
            .apply()
    }

    fun getDefaultSessionMinutes(context: Context): Int =
        prefs(context).getInt(KEY_DEFAULT_SESSION_MINS, 5).coerceIn(1, 60)

    fun setFocusGuardWindow(context: Context, enabled: Boolean, start: String, end: String) {
        prefs(context).edit()
            .putBoolean(KEY_FOCUS_GUARD_ENABLED, enabled)
            .putString(KEY_FOCUS_GUARD_START, start)
            .putString(KEY_FOCUS_GUARD_END, end)
            .apply()
    }

    fun isFocusGuardActiveForPackage(context: Context, pkg: String): Boolean {
        if (!isLocalShieldActive(context)) return false
        val p = prefs(context)
        if (!p.getBoolean(KEY_FOCUS_GUARD_ENABLED, false)) return false
        if (getLocalLimit(context, pkg) == null && !getLocalBlockedApps(context).contains(pkg)) {
            return false
        }
        val startMins = parseHHmm(p.getString(KEY_FOCUS_GUARD_START, "17:00") ?: "17:00")
        val endMins = parseHHmm(p.getString(KEY_FOCUS_GUARD_END, "20:00") ?: "20:00")
        val cal = java.util.Calendar.getInstance()
        val nowMins = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 +
            cal.get(java.util.Calendar.MINUTE)
        return if (startMins <= endMins) {
            nowMins in startMins until endMins
        } else {
            nowMins >= startMins || nowMins < endMins
        }
    }

    fun setLastBlockDebug(context: Context, message: String) {
        val stamp = SimpleDateFormat("HH:mm:ss", Locale.US).format(Date())
        prefs(context).edit()
            .putString("last_block_debug", "$stamp · $message")
            .apply()
    }

    fun getLastBlockDebug(context: Context): String =
        prefs(context).getString("last_block_debug", "") ?: ""
}
