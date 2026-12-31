import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';
import 'habit_storage_service.dart';
import 'shield_service.dart';
import '../config/badges_config.dart';
import '../config/countries.dart';
import '../theme/app_theme.dart';

class ArenaTierConfig {
  final String name;
  final int minPoints;
  final Color color;

  const ArenaTierConfig({
    required this.name,
    required this.minPoints,
    required this.color,
  });

  static const List<ArenaTierConfig> tiers = [
    ArenaTierConfig(name: 'Bronze', minPoints: 0, color: AppStatsColors.coral),
    ArenaTierConfig(name: 'Silver', minPoints: 150, color: Color(0xFFC0C7D4)),
    ArenaTierConfig(name: 'Gold', minPoints: 400, color: AppStatsColors.yellow),
    ArenaTierConfig(name: 'Platinum', minPoints: 800, color: AppStatsColors.sky),
  ];

  static ArenaTierConfig forPoints(int points) {
    ArenaTierConfig current = tiers.first;
    for (final t in tiers) {
      if (points >= t.minPoints) {
        current = t;
      }
    }
    return current;
  }

  static ArenaTierConfig? nextTierForPoints(int points) {
    for (final t in tiers) {
      if (points < t.minPoints) return t;
    }
    return null;
  }
}

class PublicProfile {
  final String uid;
  final String username;
  final int level;
  final int streak;
  final int weeklyPoints;
  final String weekId;
  final String tier;
  final bool showOnLeaderboards;
  final DateTime? updatedAt;
  final int? totalHabitsDone;
  final int? forgedBadgesCount;
  final int? bestStreak;
  final String? countryCode;

  const PublicProfile({
    required this.uid,
    required this.username,
    required this.level,
    required this.streak,
    required this.weeklyPoints,
    required this.weekId,
    required this.tier,
    this.showOnLeaderboards = false,
    this.updatedAt,
    this.totalHabitsDone,
    this.forgedBadgesCount,
    this.bestStreak,
    this.countryCode,
  });

  factory PublicProfile.fromMap(String uid, Map<String, dynamic> map) {
    final ts = map['updatedAt'];
    return PublicProfile(
      uid: uid,
      username: map['username']?.toString() ?? '',
      level: (map['level'] as num?)?.toInt() ?? 1,
      streak: (map['streak'] as num?)?.toInt() ?? 0,
      weeklyPoints: (map['weeklyPoints'] as num?)?.toInt() ?? 0,
      weekId: map['weekId']?.toString() ?? '',
      tier: map['tier']?.toString() ?? 'Bronze',
      showOnLeaderboards: map['showOnLeaderboards'] == true,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
      totalHabitsDone: (map['totalHabitsDone'] as num?)?.toInt(),
      forgedBadgesCount: (map['forgedBadgesCount'] as num?)?.toInt(),
      bestStreak: (map['bestStreak'] as num?)?.toInt(),
      countryCode: normalizeCountryCode(map['countryCode']?.toString()),
    );
  }
}

class FriendEntry {
  final String uid;
  final String username;
  final PublicProfile? profile;

  const FriendEntry({
    required this.uid,
    required this.username,
    this.profile,
  });
}

class ArenaEntry {
  final String uid;
  final String username;
  final int level;
  final int streak;
  final int weeklyPoints;
  final String tier;
  final bool isMe;
  final bool isHidden;
  final int? totalHabitsDone;
  final int? forgedBadgesCount;
  final int? bestStreak;
  final String? countryCode;
  final DateTime? updatedAt;

  const ArenaEntry({
    required this.uid,
    required this.username,
    required this.level,
    required this.streak,
    required this.weeklyPoints,
    required this.tier,
    required this.isMe,
    this.isHidden = false,
    this.totalHabitsDone,
    this.forgedBadgesCount,
    this.bestStreak,
    this.countryCode,
    this.updatedAt,
  });
}

class RivalMatchup {
  final ArenaEntry rival;
  final int delta; // positive => user is ahead by delta; negative => behind by -delta

  const RivalMatchup({required this.rival, required this.delta});

  bool get isAhead => delta >= 0;

  String get deltaLabel {
    if (delta > 0) return '+$delta ahead';
    if (delta < 0) return '${-delta} behind';
    return 'Tied';
  }
}

class ArenaSnapshot {
  final ArenaEntry me;
  final List<FriendEntry> friends;
  final List<ArenaEntry> leaderboard;
  final int myRank;
  final RivalMatchup? rivalMatchup;
  final String weekId;

  const ArenaSnapshot({
    required this.me,
    required this.friends,
    required this.leaderboard,
    required this.myRank,
    required this.rivalMatchup,
    required this.weekId,
  });
}

class RivalsException implements Exception {
  final String message;
  const RivalsException(this.message);

  @override
  String toString() => message;
}

class RivalsService extends ChangeNotifier {
  RivalsService._();
  static final RivalsService instance = RivalsService._();

  static const String _optInKey = 'pm_rivals_opted_in';
  static const String _showKey = 'pm_rivals_show_on_leaderboards';
  static const String _usernameKey = 'pm_rivals_username';
  static const String _countryKey = 'pm_rivals_country_code';
  static const int globalLegendsMinLevel = 7;
  static const int globalLegendsMinStreak = 365;
  static final RegExp _usernameRegex = RegExp(r'^[a-z0-9_]{3,20}$');

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  Timer? _debounceTimer;

  bool _hasOptedIn = false;
  bool _showOnLeaderboards = false;
  String? _username;
  String? _countryCode;
  List<FriendEntry> _friends = [];

  bool get hasOptedIn => _hasOptedIn;
  bool get showOnLeaderboards => _showOnLeaderboards;
  String? get username => _username;
  String? get countryCode => _countryCode;
  List<FriendEntry> get friends => List.unmodifiable(_friends);
  bool get isSignedIn => AuthService.instance.currentUser != null;

  static bool isValidUsername(String raw) =>
      _usernameRegex.hasMatch(raw.trim().toLowerCase());

  static String normalizeUsername(String raw) => raw.trim().toLowerCase();

  /// Returns the Monday date (`YYYY-MM-DD`) of the week containing [now].
  /// All weekly points reset on Monday when `weekId` changes.
  static String currentWeekId([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final monday = DateTime(dt.year, dt.month, dt.day)
        .subtract(Duration(days: dt.weekday - 1));
    return '${monday.year.toString().padLeft(4, '0')}-'
        '${monday.month.toString().padLeft(2, '0')}-'
        '${monday.day.toString().padLeft(2, '0')}';
  }

  /// Multi-year 10-level Forge ladder:
  /// L1 Fast Start (0d), L2 Momentum (7d), L3 Locked In (21d), L4 Elite (45d),
  /// L5 Master (90d), L6 Grandmaster (180d).
  /// Strict ZERO-MISS lock (every habit added must be completed, 0 missed):
  /// L7 Legend (365 zero-miss days · unlocks Global Legends),
  /// L8 Titan (730 zero-miss days / 2y),
  /// L9 Mythic (1095 zero-miss days / 3y),
  /// L10 Immortal (1825 zero-miss days / 5y).
  static int levelForStreak(int streak, {int perfectStreak = 0}) {
    if (streak < 7) return 1;
    if (streak < 21) return 2;
    if (streak < 45) return 3;
    if (streak < 90) return 4;
    if (streak < 180) return 5;
    if (streak < 365 || perfectStreak < 365) return 6;
    if (streak < 730 || perfectStreak < 730) return 7;
    if (streak < 1095 || perfectStreak < 1095) return 8;
    if (streak < 1825 || perfectStreak < 1825) return 9;
    return 10;
  }

  /// Computes weekly points from Monday of the current week through today:
  /// - 10 pts per habit completed
  /// - +20 pts for a full day (all habits completed)
  /// - +1 pt per 5 focus minutes
  /// - +streak bonus (streak * 5, capped at 100)
  ///
  /// NOTE: Client-side points can be cheated and should later be verified
  /// by a Cloud Function.
  static Future<({
    int points,
    int streak,
    int level,
    String weekId,
    String tier,
    int totalHabitsDone,
    int forgedBadgesCount,
    int bestStreak,
    int perfectStreak,
  })> computeWeeklyStats() async {
    final now = DateTime.now();
    final weekId = currentWeekId(now);
    final todayStr = now.toIso8601String().substring(0, 10);
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.loadStreak();
    final perfectStreak = await HabitStorageService.loadPerfectStreak();
    final loadedBestStreak = await HabitStorageService.loadBestStreak();
    final history = await HabitStorageService.loadHistory();
    final focusMinsSinceMonday = await FocusStorage.loadMinutesSinceMonday();
    final focusWeekMins = await FocusStorage.loadWeekMinutes();
    final focusTotalMins = await FocusStorage.loadTotalMinutes();
    final totalHabitsDone = await HabitStorageService.loadTotalHabitsDone();
    final perfectDays = await HabitStorageService.loadPerfectDaysCount();
    final blockedAttempts = ShieldService.instance.blockedAttempts;

    final todayDone = habits.where((h) => h.done).length;
    final todayTotal = habits.length;

    int habitPoints = 0;
    final daysInWeek = now.weekday; // 1 (Mon) .. 7 (Sun)
    for (int i = 0; i < daysInWeek; i++) {
      final key = monday.add(Duration(days: i)).toIso8601String().substring(0, 10);
      int done = 0;
      int total = 0;
      if (key == todayStr) {
        done = todayDone;
        total = todayTotal;
      } else if (history.containsKey(key)) {
        done = (history[key]!['done'] as num?)?.toInt() ?? 0;
        total = (history[key]!['total'] as num?)?.toInt() ?? 0;
      }
      habitPoints += done * 10;
      if (total > 0 && done >= total) {
        habitPoints += 20;
      }
    }

    final focusPoints = focusMinsSinceMonday ~/ 5;
    final streakBonus = (streak * 5).clamp(0, 100);
    final totalPoints = (habitPoints + focusPoints + streakBonus).clamp(0, 1000000);
    final level = levelForStreak(streak, perfectStreak: perfectStreak);
    final tier = ArenaTierConfig.forPoints(totalPoints).name;
    final forgedBadgesCount = countForgedBadges(
      todayDone: todayDone,
      streak: streak,
      focusWeekMins: focusWeekMins,
      focusTotalMins: focusTotalMins,
      totalHabitsDone: totalHabitsDone,
      perfectDays: perfectDays,
      perfectStreak: perfectStreak,
      blockedAttempts: blockedAttempts,
    ).clamp(0, 100);
    final bestStreak =
        (loadedBestStreak < streak ? streak : loadedBestStreak).clamp(0, 100000);

    return (
      points: totalPoints,
      streak: streak,
      level: level,
      weekId: weekId,
      tier: tier,
      totalHabitsDone: totalHabitsDone.clamp(0, 1000000),
      forgedBadgesCount: forgedBadgesCount,
      bestStreak: bestStreak,
      perfectStreak: perfectStreak,
    );
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _hasOptedIn = prefs.getBool(_optInKey) ?? false;
    _showOnLeaderboards = prefs.getBool(_showKey) ?? false;
    _username = prefs.getString(_usernameKey);
    _countryCode = normalizeCountryCode(prefs.getString(_countryKey));

    final user = AuthService.instance.currentUser;
    if (user != null) {
      await _hydrateFromFirestore(user.uid);
    }
    notifyListeners();
  }

  Future<void> _hydrateFromFirestore(String uid) async {
    try {
      final profileSnap =
          await _db.collection('publicProfiles').doc(uid).get();
      if (profileSnap.exists) {
        final data = profileSnap.data();
        final uname = data?['username']?.toString();
        if (uname != null && uname.isNotEmpty) {
          final show = data?['showOnLeaderboards'] == true;
          final remoteCountry =
              normalizeCountryCode(data?['countryCode']?.toString());
          _username = uname;
          _hasOptedIn = true;
          _showOnLeaderboards = show;
          if (remoteCountry != null) _countryCode = remoteCountry;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_optInKey, true);
          await prefs.setBool(_showKey, show);
          await prefs.setString(_usernameKey, uname);
          if (remoteCountry != null) {
            await prefs.setString(_countryKey, remoteCountry);
          }
        }
      }
    } catch (_) {
      // Non-fatal offline fallback
    }
  }

  Future<void> _saveLocalPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_optInKey, _hasOptedIn);
    await prefs.setBool(_showKey, _showOnLeaderboards);
    if (_username != null && _username!.isNotEmpty) {
      await prefs.setString(_usernameKey, _username!);
    } else {
      await prefs.remove(_usernameKey);
    }
    if (_countryCode != null && _countryCode!.isNotEmpty) {
      await prefs.setString(_countryKey, _countryCode!);
    } else {
      await prefs.remove(_countryKey);
    }
  }

  /// Claims [rawUsername] atomically in `usernames/{username}` and sets
  /// leaderboard visibility and optional ISO country code.
  Future<void> claimUsernameAndSetVisibility({
    required String rawUsername,
    required bool showOnLeaderboards,
    String? countryCode,
    bool updateCountry = false,
  }) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      throw const RivalsException('Please sign in first to join Rivals.');
    }

    final normalized = normalizeUsername(rawUsername);
    if (!isValidUsername(normalized)) {
      throw const RivalsException(
        'Username must be 3–20 characters using only a–z, 0–9, or _.',
      );
    }

    final oldUsername = _username;
    final uid = user.uid;

    try {
      await _db.runTransaction((tx) async {
        final newRef = _db.collection('usernames').doc(normalized);
        final newSnap = await tx.get(newRef);

        final shouldCheckOld = oldUsername != null &&
            oldUsername.isNotEmpty &&
            oldUsername != normalized;
        final oldRef = shouldCheckOld
            ? _db.collection('usernames').doc(oldUsername)
            : null;
        final oldSnap = oldRef != null ? await tx.get(oldRef) : null;

        if (newSnap.exists) {
          final existingUid = newSnap.data()?['uid']?.toString();
          if (existingUid != uid) {
            throw const RivalsException('That username is already taken.');
          }
        } else {
          tx.set(newRef, {'uid': uid});
        }

        if (oldRef != null &&
            oldSnap != null &&
            oldSnap.exists &&
            oldSnap.data()?['uid']?.toString() == uid) {
          tx.delete(oldRef);
        }
      });
    } on RivalsException {
      rethrow;
    } catch (e) {
      throw RivalsException('Could not save username: $e');
    }

    _username = normalized;
    _hasOptedIn = true;
    _showOnLeaderboards = showOnLeaderboards;
    if (updateCountry) {
      _countryCode = normalizeCountryCode(countryCode);
    }
    await _saveLocalPrefs();

    if (showOnLeaderboards) {
      await syncPublicProfileNow();
    } else {
      await _deletePublicProfileDoc(uid);
    }
    notifyListeners();
  }

  Future<void> setCountryCode(String? code) async {
    _countryCode = normalizeCountryCode(code);
    await _saveLocalPrefs();
    if (_showOnLeaderboards && _username != null && _username!.isNotEmpty) {
      await syncPublicProfileNow();
    }
    notifyListeners();
  }

  Future<void> setShowOnLeaderboards(bool show) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      throw const RivalsException('Please sign in first.');
    }
    if (show && (_username == null || _username!.isEmpty)) {
      throw const RivalsException('Choose a username first.');
    }

    _showOnLeaderboards = show;
    _hasOptedIn = true;
    await _saveLocalPrefs();

    if (show) {
      await syncPublicProfileNow();
    } else {
      await _deletePublicProfileDoc(user.uid);
    }
    notifyListeners();
  }

  /// Removes `publicProfiles/{uid}` and releases `usernames/{username}`.
  Future<void> deletePublicProfile() async {
    final user = AuthService.instance.currentUser;
    if (user != null) {
      await _deletePublicProfileDoc(user.uid);
      if (_username != null && _username!.isNotEmpty) {
        try {
          await _db.collection('usernames').doc(_username!).delete();
        } catch (_) {}
      }
    }
    _username = null;
    _showOnLeaderboards = false;
    _hasOptedIn = false;
    await _saveLocalPrefs();
    notifyListeners();
  }

  Future<void> _deletePublicProfileDoc(String uid) async {
    try {
      await _db.collection('publicProfiles').doc(uid).delete();
    } catch (_) {}
  }

  void scheduleProfileSync() {
    if (!_showOnLeaderboards || _username == null || _username!.isEmpty) return;
    if (AuthService.instance.currentUser == null) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 2), () {
      syncPublicProfileNow();
    });
  }

  Future<void> syncPublicProfileNow() async {
    final user = AuthService.instance.currentUser;
    final uname = _username;
    if (user == null || uname == null || uname.isEmpty || !_showOnLeaderboards) {
      return;
    }
    final stats = await computeWeeklyStats();
    try {
      // NOTE: Client-side points can be cheated and should later be verified
      // by a Cloud Function.
      final payload = <String, dynamic>{
        'username': uname,
        'level': stats.level.clamp(1, 10),
        'streak': stats.streak,
        'weeklyPoints': stats.points,
        'weekId': stats.weekId,
        'tier': stats.tier,
        'showOnLeaderboards': true,
        'totalHabitsDone': stats.totalHabitsDone.clamp(0, 1000000),
        'forgedBadgesCount': stats.forgedBadgesCount.clamp(0, 100),
        'bestStreak': stats.bestStreak.clamp(0, 100000),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      final normalizedCountry = normalizeCountryCode(_countryCode);
      if (normalizedCountry != null) {
        payload['countryCode'] = normalizedCountry;
      }
      await _db.collection('publicProfiles').doc(user.uid).set(payload);
    } catch (_) {
      // Ignore transient network errors during background sync
    }
  }

  Future<void> addFriendByUsername(String rawUsername) async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      throw const RivalsException('Please sign in to add friends.');
    }

    final normalized = normalizeUsername(rawUsername);
    if (!isValidUsername(normalized)) {
      throw const RivalsException(
        'Enter a valid username (3–20 chars: a–z, 0–9, _).',
      );
    }

    final unameSnap = await _db.collection('usernames').doc(normalized).get();
    if (!unameSnap.exists) {
      throw RivalsException('User "$normalized" not found.');
    }

    final friendUid = unameSnap.data()?['uid']?.toString() ?? '';
    if (friendUid.isEmpty) {
      throw RivalsException('User "$normalized" not found.');
    }
    if (friendUid == user.uid) {
      throw const RivalsException("You can't add yourself as a friend.");
    }

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('friends')
        .doc(friendUid)
        .set({
      'username': normalized,
      'addedAt': FieldValue.serverTimestamp(),
    });

    await refreshFriends();
  }

  Future<void> removeFriend(String friendUid) async {
    final user = AuthService.instance.currentUser;
    if (user == null) return;
    await _db
        .collection('users')
        .doc(user.uid)
        .collection('friends')
        .doc(friendUid)
        .delete();
    _friends = _friends.where((f) => f.uid != friendUid).toList();
    notifyListeners();
  }

  Future<List<FriendEntry>> refreshFriends() async {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      _friends = [];
      return [];
    }

    final snap = await _db
        .collection('users')
        .doc(user.uid)
        .collection('friends')
        .orderBy('addedAt', descending: false)
        .get();

    final entries = <FriendEntry>[];
    for (final doc in snap.docs) {
      final friendUid = doc.id;
      final storedName = doc.data()['username']?.toString() ?? 'friend';
      PublicProfile? profile;
      try {
        final profSnap =
            await _db.collection('publicProfiles').doc(friendUid).get();
        if (profSnap.exists && profSnap.data() != null) {
          profile = PublicProfile.fromMap(friendUid, profSnap.data()!);
        }
      } catch (_) {}
      entries.add(FriendEntry(
        uid: friendUid,
        username: profile?.username.isNotEmpty == true
            ? profile!.username
            : storedName,
        profile: profile,
      ));
    }

    _friends = entries;
    notifyListeners();
    return entries;
  }

  Future<ArenaSnapshot> loadArenaSnapshot() async {
    final user = AuthService.instance.currentUser;
    final myStats = await computeWeeklyStats();
    final meEntry = ArenaEntry(
      uid: user?.uid ?? 'local',
      username: (_username != null && _username!.isNotEmpty)
          ? _username!
          : 'you',
      level: myStats.level,
      streak: myStats.streak,
      weeklyPoints: myStats.points,
      tier: myStats.tier,
      isMe: true,
      totalHabitsDone: myStats.totalHabitsDone,
      forgedBadgesCount: myStats.forgedBadgesCount,
      bestStreak: myStats.bestStreak,
      countryCode: _countryCode,
      updatedAt: DateTime.now(),
    );

    if (user == null) {
      return ArenaSnapshot(
        me: meEntry,
        friends: const [],
        leaderboard: [meEntry],
        myRank: 1,
        rivalMatchup: null,
        weekId: myStats.weekId,
      );
    }

    if (_showOnLeaderboards && _username != null && _username!.isNotEmpty) {
      await syncPublicProfileNow();
    }

    final friendsList = await refreshFriends();
    final entries = <ArenaEntry>[meEntry];

    for (final f in friendsList) {
      final p = f.profile;
      if (p == null) {
        entries.add(ArenaEntry(
          uid: f.uid,
          username: f.username,
          level: 1,
          streak: 0,
          weeklyPoints: 0,
          tier: 'Bronze',
          isMe: false,
          isHidden: true,
        ));
      } else {
        final isCurrentWeek = p.weekId == myStats.weekId;
        final pts = isCurrentWeek ? p.weeklyPoints : 0;
        entries.add(ArenaEntry(
          uid: f.uid,
          username: p.username.isNotEmpty ? p.username : f.username,
          level: p.level,
          streak: p.streak,
          weeklyPoints: pts,
          tier: ArenaTierConfig.forPoints(pts).name,
          isMe: false,
          totalHabitsDone: p.totalHabitsDone,
          forgedBadgesCount: p.forgedBadgesCount,
          bestStreak: p.bestStreak,
          countryCode: p.countryCode,
          updatedAt: p.updatedAt,
        ));
      }
    }

    // Automatically include other opted-in users so Momentum Arena shows real
    // players even without manual @username adding (uses existing index).
    final seenUids = entries.map((e) => e.uid).toSet();
    try {
      final snap = await _db
          .collection('publicProfiles')
          .where('showOnLeaderboards', isEqualTo: true)
          .orderBy('streak', descending: true)
          .limit(20)
          .get();
      for (final doc in snap.docs) {
        if (seenUids.contains(doc.id)) continue;
        final p = PublicProfile.fromMap(doc.id, doc.data());
        if (p.username.isEmpty) continue;
        final isCurrentWeek = p.weekId == myStats.weekId;
        final pts = isCurrentWeek ? p.weeklyPoints : 0;
        entries.add(ArenaEntry(
          uid: p.uid,
          username: p.username,
          level: p.level,
          streak: p.streak,
          weeklyPoints: pts,
          tier: ArenaTierConfig.forPoints(pts).name,
          isMe: false,
          totalHabitsDone: p.totalHabitsDone,
          forgedBadgesCount: p.forgedBadgesCount,
          bestStreak: p.bestStreak,
          countryCode: p.countryCode,
          updatedAt: p.updatedAt,
        ));
        seenUids.add(p.uid);
      }
    } catch (_) {
      // Keep friends + self if offline or query temporarily unavailable.
    }

    entries.sort((a, b) {
      final st = b.streak.compareTo(a.streak);
      if (st != 0) return st;
      final pts = b.weeklyPoints.compareTo(a.weeklyPoints);
      if (pts != 0) return pts;
      if (a.isMe != b.isMe) return a.isMe ? -1 : 1;
      return a.username.compareTo(b.username);
    });

    final myRank = entries.indexWhere((e) => e.isMe) + 1;
    final rivalMatchup = _computeRivalMatchup(meEntry, entries);

    return ArenaSnapshot(
      me: meEntry,
      friends: friendsList,
      leaderboard: entries,
      myRank: myRank,
      rivalMatchup: rivalMatchup,
      weekId: myStats.weekId,
    );
  }

  /// Generates 1-2 uppercase initials from a username or display name.
  static String initialsForName(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'^@+'), '');
    if (cleaned.isEmpty) return '?';
    final parts = cleaned
        .split(RegExp(r'[\s_\-\.]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (cleaned.length >= 2) {
      return cleaned.substring(0, 2).toUpperCase();
    }
    return cleaned[0].toUpperCase();
  }

  /// Pure helper finding the rival matchup by streak days.
  /// Picks the closest rival strictly ABOVE me in streak; if I am already #1
  /// (no rival has a higher streak), returns the closest rival below/tied so
  /// the UI can display my lead.
  static RivalMatchup? computeRivalMatchupByStreak(
    ArenaEntry me,
    List<ArenaEntry> sortedLeaderboard,
  ) {
    final others =
        sortedLeaderboard.where((e) => !e.isMe && !e.isHidden).toList();
    if (others.isEmpty) return null;

    // Closest rival strictly above me in streak days.
    final above = others.where((e) => e.streak > me.streak).toList()
      ..sort((a, b) => a.streak.compareTo(b.streak));
    if (above.isNotEmpty) {
      final rival = above.first;
      return RivalMatchup(
        rival: rival,
        delta: me.streak - rival.streak, // negative -> behind in streak days
      );
    }

    // Already #1 or tied at the top: compare against closest rival below/tied.
    others.sort((a, b) => b.streak.compareTo(a.streak));
    final rival = others.first;
    return RivalMatchup(
      rival: rival,
      delta: me.streak - rival.streak, // >= 0 -> ahead or tied
    );
  }

  RivalMatchup? _computeRivalMatchup(
    ArenaEntry me,
    List<ArenaEntry> sortedLeaderboard,
  ) =>
      computeRivalMatchupByStreak(me, sortedLeaderboard);

  /// Ranks Global Legends high-to-low by streak:
  /// 1. Streak days (longest first)
  /// 2. Level (highest first)
  /// 3. Forged badges count (most first)
  /// 4. Weekly points (highest first)
  /// 5. Username (alphabetical tie-breaker)
  static List<PublicProfile> sortGlobalLegends(List<PublicProfile> profiles) {
    final sorted = List<PublicProfile>.from(profiles);
    sorted.sort((a, b) {
      final st = b.streak.compareTo(a.streak);
      if (st != 0) return st;
      final lvl = b.level.compareTo(a.level);
      if (lvl != 0) return lvl;
      final badges =
          (b.forgedBadgesCount ?? -1).compareTo(a.forgedBadgesCount ?? -1);
      if (badges != 0) return badges;
      final pts = b.weeklyPoints.compareTo(a.weeklyPoints);
      if (pts != 0) return pts;
      return a.username.compareTo(b.username);
    });
    return sorted;
  }

  /// Queries top opted-in users worldwide from `publicProfiles` ordered by
  /// `streak DESC` (uses existing READY composite index
  /// `showOnLeaderboards ASC, streak DESC`, requires sign-in, respects the
  /// Firestore `limit <= 20` rule). Never returns fake profiles.
  Future<GlobalLegendsResult> loadGlobalLegends({
    int limit = 10,
    String? countryCode,
  }) async {
    final normalizedCountry = normalizeCountryCode(countryCode);
    final user = AuthService.instance.currentUser;
    if (user == null) {
      return GlobalLegendsResult(
        profiles: const [],
        signedIn: false,
        hasError: false,
        countryCode: normalizedCountry,
      );
    }

    final safeLimit = limit.clamp(1, 20);
    try {
      final snap = await _db
          .collection('publicProfiles')
          .where('showOnLeaderboards', isEqualTo: true)
          .orderBy('streak', descending: true)
          .limit(20)
          .get();
      final filtered = snap.docs
          .map((d) => PublicProfile.fromMap(d.id, d.data()))
          .where((p) =>
              p.username.isNotEmpty &&
              (normalizedCountry == null ||
                  normalizeCountryCode(p.countryCode) == normalizedCountry))
          .toList();
      final ranked = sortGlobalLegends(filtered).take(safeLimit).toList();
      return GlobalLegendsResult(
        profiles: ranked,
        signedIn: true,
        hasError: false,
        currentUid: user.uid,
        countryCode: normalizedCountry,
      );
    } catch (_) {
      return GlobalLegendsResult(
        profiles: const [],
        signedIn: true,
        hasError: true,
        currentUid: user.uid,
        countryCode: normalizedCountry,
      );
    }
  }
}

class GlobalLegendsResult {
  final List<PublicProfile> profiles;
  final bool signedIn;
  final bool hasError;
  final String? currentUid;
  final String? countryCode;

  const GlobalLegendsResult({
    required this.profiles,
    required this.signedIn,
    required this.hasError,
    this.currentUid,
    this.countryCode,
  });
}
