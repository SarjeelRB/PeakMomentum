import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'habit_storage_service.dart';
import 'notification_service.dart';
import 'rivals_service.dart';
import 'shield_service.dart';

const String _familySyncTaskName = 'pm_family_link_periodic_sync';
const String _familySyncUniqueName = 'pm_family_link_sync_15m';

@pragma('vm:entry-point')
void familyLinkWorkmanagerDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return true;

      final db = FirebaseFirestore.instance;

      // Check for new incoming Family Link invites even while the app is closed.
      await FamilyService.checkAndNotifyIncomingInvites(db: db, uid: uid);

      final snap = await db
          .collection('links')
          .where('childUid', isEqualTo: uid)
          .where('status', isEqualTo: 'active')
          .get();

      final activeLinks = snap.docs.map(FamilyLink.fromDoc).toList();
      // Always sync parent rules even when empty so removed/ended links clear
      // previously enforced parent blocks on the child phone.
      await FamilyService.syncAndApplyParentRulesForLinks(
        db: db,
        links: activeLinks,
      );

      if (activeLinks.isEmpty) return true;

      await FamilyService.uploadTodaySnapshotForLinks(
        db: db,
        linkIds: activeLinks.map((l) => l.id).toList(),
      );
      return true;
    } catch (_) {
      return true;
    }
  });
}

enum FamilyLinkStatus {
  pending,
  active,
  paused,
  declined,
  ended;

  static FamilyLinkStatus fromString(String? raw) {
    switch (raw) {
      case 'active':
        return FamilyLinkStatus.active;
      case 'paused':
        return FamilyLinkStatus.paused;
      case 'declined':
        return FamilyLinkStatus.declined;
      case 'ended':
        return FamilyLinkStatus.ended;
      case 'pending':
      default:
        return FamilyLinkStatus.pending;
    }
  }

  String get value => name;
}

class FamilyLink {
  final String id;
  final String parentUid;
  final String parentName;
  final String? parentUsername;
  final String? childUid;
  final String childName;
  final String? invitedChildUid;
  final String? invitedUsername;
  final FamilyLinkStatus status;
  final String inviteCode;
  final DateTime? expiresAt;
  final DateTime? acceptedAt;
  final DateTime? createdAt;

  const FamilyLink({
    required this.id,
    required this.parentUid,
    required this.parentName,
    this.parentUsername,
    this.childUid,
    required this.childName,
    this.invitedChildUid,
    this.invitedUsername,
    required this.status,
    required this.inviteCode,
    this.expiresAt,
    this.acceptedAt,
    this.createdAt,
  });

  bool get isDirectInvite =>
      invitedChildUid != null && invitedChildUid!.isNotEmpty;

  bool get isExpired =>
      status == FamilyLinkStatus.pending &&
      expiresAt != null &&
      DateTime.now().isAfter(expiresAt!);

  String get formattedCode => FamilyService.formatInviteCode(inviteCode);

  factory FamilyLink.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return FamilyLink(
      id: doc.id,
      parentUid: data['parentUid'] as String? ?? '',
      parentName: data['parentName'] as String? ?? 'Parent',
      parentUsername: data['parentUsername'] as String?,
      childUid: data['childUid'] as String?,
      childName: data['childName'] as String? ?? 'Child',
      invitedChildUid: data['invitedChildUid'] as String?,
      invitedUsername: data['invitedUsername'] as String?,
      status: FamilyLinkStatus.fromString(data['status'] as String?),
      inviteCode: data['inviteCode'] as String? ?? '',
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate(),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

class ChildLinkPermissions {
  final bool shareUsage;
  final bool shareHabits;
  final bool allowLimits;

  const ChildLinkPermissions({
    this.shareUsage = true,
    this.shareHabits = true,
    this.allowLimits = true,
  });

  ChildLinkPermissions copyWith({
    bool? shareUsage,
    bool? shareHabits,
    bool? allowLimits,
  }) {
    return ChildLinkPermissions(
      shareUsage: shareUsage ?? this.shareUsage,
      shareHabits: shareHabits ?? this.shareHabits,
      allowLimits: allowLimits ?? this.allowLimits,
    );
  }
}

class UsageAppEntry {
  final String package;
  final String label;
  final int minutes;
  final int opens;
  final String category;

  const UsageAppEntry({
    required this.package,
    required this.label,
    required this.minutes,
    required this.opens,
    required this.category,
  });

  factory UsageAppEntry.fromMap(Map<String, dynamic> map) {
    return UsageAppEntry(
      package: map['package'] as String? ?? '',
      label: map['label'] as String? ?? map['package'] as String? ?? 'App',
      minutes: (map['minutes'] as num?)?.toInt() ?? 0,
      opens: (map['opens'] as num?)?.toInt() ?? 0,
      category: map['category'] as String? ?? 'other',
    );
  }

  Map<String, dynamic> toMap() => {
        'package': package,
        'label': label,
        'minutes': minutes,
        'opens': opens,
        'category': category,
      };
}

class DailyUsage {
  final String date;
  final int totalScreenMinutes;
  final int pickups;
  final List<int> hourly;
  final int lateNightMinutes;
  final Map<String, int> categories;
  final List<UsageAppEntry> apps;
  final DateTime? updatedAt;

  const DailyUsage({
    required this.date,
    this.totalScreenMinutes = 0,
    this.pickups = 0,
    this.hourly = const [],
    this.lateNightMinutes = 0,
    this.categories = const {},
    this.apps = const [],
    this.updatedAt,
  });

  factory DailyUsage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawHourly = data['hourly'] as List<dynamic>? ?? const [];
    final hourly = List<int>.generate(
      24,
      (i) => i < rawHourly.length ? (rawHourly[i] as num?)?.toInt() ?? 0 : 0,
    );
    final rawCats = data['categories'] as Map<String, dynamic>? ?? const {};
    final cats = <String, int>{
      'social': (rawCats['social'] as num?)?.toInt() ?? 0,
      'video': (rawCats['video'] as num?)?.toInt() ?? 0,
      'game': (rawCats['game'] as num?)?.toInt() ?? 0,
      'audio': (rawCats['audio'] as num?)?.toInt() ?? 0,
      'productivity': (rawCats['productivity'] as num?)?.toInt() ?? 0,
      'other': (rawCats['other'] as num?)?.toInt() ?? 0,
    };
    final rawApps = data['apps'] as List<dynamic>? ?? const [];
    final apps = rawApps
        .whereType<Map>()
        .map((e) => UsageAppEntry.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return DailyUsage(
      date: doc.id,
      totalScreenMinutes: (data['totalScreenMinutes'] as num?)?.toInt() ?? 0,
      pickups: (data['pickups'] as num?)?.toInt() ?? 0,
      hourly: hourly,
      lateNightMinutes: (data['lateNightMinutes'] as num?)?.toInt() ?? 0,
      categories: cats,
      apps: apps,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

class HabitCheckEntry {
  final String name;
  final bool done;

  const HabitCheckEntry({required this.name, required this.done});

  factory HabitCheckEntry.fromMap(Map<String, dynamic> map) {
    return HabitCheckEntry(
      name: map['name'] as String? ?? 'Habit',
      done: map['done'] == true,
    );
  }

  Map<String, dynamic> toMap() => {'name': name, 'done': done};
}

class DailyProgress {
  final String date;
  final int streak;
  final int bestStreak;
  final int habitsDone;
  final int habitsTotal;
  final int pct;
  final int focusMins;
  final List<HabitCheckEntry> habits;
  final DateTime? updatedAt;

  const DailyProgress({
    required this.date,
    this.streak = 0,
    this.bestStreak = 0,
    this.habitsDone = 0,
    this.habitsTotal = 0,
    this.pct = 0,
    this.focusMins = 0,
    this.habits = const [],
    this.updatedAt,
  });

  factory DailyProgress.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawHabits = data['habits'] as List<dynamic>? ?? const [];
    final habits = rawHabits
        .whereType<Map>()
        .map((e) => HabitCheckEntry.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return DailyProgress(
      date: doc.id,
      streak: (data['streak'] as num?)?.toInt() ?? 0,
      bestStreak: (data['bestStreak'] as num?)?.toInt() ?? 0,
      habitsDone: (data['habitsDone'] as num?)?.toInt() ?? 0,
      habitsTotal: (data['habitsTotal'] as num?)?.toInt() ?? 0,
      pct: (data['pct'] as num?)?.toInt() ?? 0,
      focusMins: (data['focusMins'] as num?)?.toInt() ?? 0,
      habits: habits,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

class ParentAppLimit {
  final String packageName;
  final int dailyMinutes;
  final int maxOpens;
  final bool blocked;
  final DateTime? updatedAt;

  const ParentAppLimit({
    required this.packageName,
    this.dailyMinutes = 30,
    this.maxOpens = 5,
    this.blocked = false,
    this.updatedAt,
  });

  factory ParentAppLimit.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ParentAppLimit(
      packageName: doc.id,
      dailyMinutes: (data['dailyMinutes'] as num?)?.toInt() ?? 30,
      maxOpens: (data['maxOpens'] as num?)?.toInt() ?? 5,
      blocked: data['blocked'] == true,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

class LimitsAck {
  final DateTime? appliedAt;
  final int limitCount;
  final bool studyEnabled;
  final Map<String, DateTime> packages;

  const LimitsAck({
    this.appliedAt,
    this.limitCount = 0,
    this.studyEnabled = false,
    this.packages = const {},
  });

  factory LimitsAck.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) return const LimitsAck();
    final data = doc.data() ?? const <String, dynamic>{};
    final rawPkgs = data['packages'] as Map<String, dynamic>? ?? const {};
    final parsed = <String, DateTime>{};
    rawPkgs.forEach((key, val) {
      if (val is Timestamp) {
        parsed[key] = val.toDate();
      } else if (val is num) {
        parsed[key] = DateTime.fromMillisecondsSinceEpoch(val.toInt());
      }
    });
    return LimitsAck(
      appliedAt: (data['appliedAt'] as Timestamp?)?.toDate(),
      limitCount: (data['limitCount'] as num?)?.toInt() ?? 0,
      studyEnabled: data['studyEnabled'] == true,
      packages: parsed,
    );
  }
}

class StudySettings {
  final bool enabled;
  final String start; // HH:mm
  final String end; // HH:mm
  final List<String> blockedPackages;

  const StudySettings({
    this.enabled = false,
    this.start = '18:00',
    this.end = '21:00',
    this.blockedPackages = const [],
  });

  factory StudySettings.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) return const StudySettings();
    final data = doc.data() ?? const <String, dynamic>{};
    final rawPkgs = data['blockedPackages'] as List<dynamic>? ?? const [];
    return StudySettings(
      enabled: data['enabled'] == true,
      start: data['start'] as String? ?? '18:00',
      end: data['end'] as String? ?? '21:00',
      blockedPackages: rawPkgs.map((e) => e.toString()).toList(),
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'start': start,
        'end': end,
        'blockedPackages': blockedPackages,
      };
}

class ChildEnforcedLimit {
  final String linkId;
  final String parentName;
  final ParentAppLimit limit;

  const ChildEnforcedLimit({
    required this.linkId,
    required this.parentName,
    required this.limit,
  });
}

class ChildEnforcedStudy {
  final String linkId;
  final String parentName;
  final StudySettings settings;

  const ChildEnforcedStudy({
    required this.linkId,
    required this.parentName,
    required this.settings,
  });
}

class FamilyService extends ChangeNotifier with WidgetsBindingObserver {
  FamilyService._();
  static final FamilyService instance = FamilyService._();

  static const String _codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const int _retentionDays = 30;
  static const String _seenInvitesPrefKey = 'pm_seen_family_invite_ids';

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Random _rng = Random.secure();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _parentLinksSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _childLinksSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _incomingInvitesSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _childLimitSubs = {};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _childStudySubs = {};

  final Map<String, List<ParentAppLimit>> _limitsByLink = {};
  final Map<String, StudySettings> _studyByLink = {};

  List<FamilyLink> _parentLinks = [];
  List<FamilyLink> _childLinks = [];
  List<FamilyLink> _incomingInvites = [];
  final Set<String> _seenInviteIds = {};
  bool _isLoading = false;
  bool _needsUsageAccess = false;
  bool _workmanagerInitialized = false;
  String? _error;

  List<FamilyLink> get parentLinks => List.unmodifiable(_parentLinks);
  List<FamilyLink> get incomingInvites => List.unmodifiable(
        _incomingInvites.where((l) => !l.isExpired).toList(),
      );
  List<FamilyLink> get childLinks => List.unmodifiable(
        _childLinks
            .where((l) =>
                l.status == FamilyLinkStatus.active ||
                l.status == FamilyLinkStatus.paused)
            .toList(),
      );
  List<FamilyLink> get activeChildLinks => List.unmodifiable(
        _childLinks.where((l) => l.status == FamilyLinkStatus.active).toList(),
      );

  bool get isLoading => _isLoading;
  bool get needsUsageAccess => _needsUsageAccess;
  String? get error => _error;

  List<ChildEnforcedLimit> get enforcedLimits {
    final out = <ChildEnforcedLimit>[];
    for (final link in activeChildLinks) {
      final list = _limitsByLink[link.id] ?? const <ParentAppLimit>[];
      for (final lim in list) {
        out.add(ChildEnforcedLimit(
          linkId: link.id,
          parentName: link.parentName,
          limit: lim,
        ));
      }
    }
    return out;
  }

  List<ChildEnforcedStudy> get enforcedStudyRules {
    final out = <ChildEnforcedStudy>[];
    for (final link in activeChildLinks) {
      final study = _studyByLink[link.id];
      if (study != null && study.enabled && study.blockedPackages.isNotEmpty) {
        out.add(ChildEnforcedStudy(
          linkId: link.id,
          parentName: link.parentName,
          settings: study,
        ));
      }
    }
    return out;
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  static String formatInviteCode(String raw) {
    final clean = normalizeInviteCode(raw);
    if (clean.length != 8) return clean;
    return '${clean.substring(0, 4)}-${clean.substring(4)}';
  }

  static String normalizeInviteCode(String raw) {
    return raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }

  static String todayDateKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> init() async {
    WidgetsBinding.instance.addObserver(this);
    await _initWorkmanager();
    _authSub?.cancel();
    _authSub = _auth.authStateChanges().listen((user) {
      if (user == null) {
        _resetState();
      } else {
        _subscribeUserLinks(user.uid);
      }
    });

    final user = _auth.currentUser;
    if (user != null) {
      _subscribeUserLinks(user.uid);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && activeChildLinks.isNotEmpty) {
      syncTodayForActiveLinks();
    }
  }

  Future<void> _initWorkmanager() async {
    if (_workmanagerInitialized || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await Workmanager().initialize(familyLinkWorkmanagerDispatcher);
      _workmanagerInitialized = true;
    } catch (_) {}
  }

  Future<void> _ensurePeriodicSyncScheduled(bool active) async {
    if (!_workmanagerInitialized || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (active) {
        await Workmanager().registerPeriodicTask(
          _familySyncUniqueName,
          _familySyncTaskName,
          frequency: const Duration(minutes: 15),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
          constraints: Constraints(networkType: NetworkType.connected),
        );
      } else {
        await Workmanager().cancelByUniqueName(_familySyncUniqueName);
      }
    } catch (_) {}
  }

  void _subscribeUserLinks(String uid) {
    _clearLinkSubscriptions();

    _parentLinksSub = _db
        .collection('links')
        .where('parentUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      _parentLinks = snap.docs.map(FamilyLink.fromDoc).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)));
      notifyListeners();
    }, onError: (_) {});

    _childLinksSub = _db
        .collection('links')
        .where('childUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      _childLinks = snap.docs.map(FamilyLink.fromDoc).toList()
        ..sort((a, b) => (b.acceptedAt ?? DateTime(2000))
            .compareTo(a.acceptedAt ?? DateTime(2000)));
      _syncChildWatchers();
      notifyListeners();
    }, onError: (_) {});

    _incomingInvitesSub = _db
        .collection('links')
        .where('invitedChildUid', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen((snap) {
      _handleIncomingInvites(snap.docs.map(FamilyLink.fromDoc).toList());
    }, onError: (_) {});

    // Keep the 15-min background check active for every signed-in Android user
    // so closed-app Family Link invites still fire local notifications.
    _ensurePeriodicSyncScheduled(true);
  }

  /// Headless-safe check for newly arrived pending Family Link invites.
  /// Shares `pm_seen_family_invite_ids` with the foreground listener so the
  /// same invite never notifies twice.
  static Future<int> checkAndNotifyIncomingInvites({
    required FirebaseFirestore db,
    required String uid,
  }) async {
    int notified = 0;
    try {
      final snap = await db
          .collection('links')
          .where('invitedChildUid', isEqualTo: uid)
          .where('status', isEqualTo: 'pending')
          .get();
      if (snap.docs.isEmpty) return 0;

      final activeIncoming = snap.docs
          .map(FamilyLink.fromDoc)
          .where((l) => !l.isExpired)
          .toList();
      if (activeIncoming.isEmpty) return 0;

      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final seen =
          (prefs.getStringList(_seenInvitesPrefKey) ?? const []).toSet();

      bool sawNew = false;
      for (final invite in activeIncoming) {
        if (!seen.contains(invite.id)) {
          seen.add(invite.id);
          sawNew = true;
          notified++;
          await NotificationService.instance.showFamilyInviteNotification(
            linkId: invite.id,
            parentName: invite.parentName,
            parentUsername: invite.parentUsername,
            backgroundSafe: true,
          );
        }
      }

      if (sawNew) {
        final list = seen.toList();
        final trimmed =
            list.length > 100 ? list.sublist(list.length - 100) : list;
        await prefs.setStringList(_seenInvitesPrefKey, trimmed);
      }
    } catch (_) {}
    return notified;
  }

  Future<void> _ensureSeenInvitesLoaded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final saved = prefs.getStringList(_seenInvitesPrefKey) ?? const [];
      _seenInviteIds.addAll(saved);
    } catch (_) {}
  }

  Future<void> _saveSeenInviteIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Keep the most recent 100 IDs bounded
      final list = _seenInviteIds.toList();
      final trimmed =
          list.length > 100 ? list.sublist(list.length - 100) : list;
      await prefs.setStringList(_seenInvitesPrefKey, trimmed);
    } catch (_) {}
  }

  Future<void> _handleIncomingInvites(List<FamilyLink> incoming) async {
    await _ensureSeenInvitesLoaded();

    final prevIds = _incomingInvites.map((l) => l.id).toSet();
    final activeIncoming = incoming.where((l) => !l.isExpired).toList()
      ..sort((a, b) => (b.createdAt ?? DateTime(2000))
          .compareTo(a.createdAt ?? DateTime(2000)));
    final nextIds = activeIncoming.map((l) => l.id).toSet();

    // Cancel notifications for invites that are no longer pending
    for (final goneId in prevIds.difference(nextIds)) {
      await NotificationService.instance.cancelFamilyInviteNotification(goneId);
    }

    bool sawNew = false;
    for (final invite in activeIncoming) {
      if (!_seenInviteIds.contains(invite.id)) {
        _seenInviteIds.add(invite.id);
        sawNew = true;
        await NotificationService.instance.showFamilyInviteNotification(
          linkId: invite.id,
          parentName: invite.parentName,
          parentUsername: invite.parentUsername,
        );
      }
    }
    if (sawNew) {
      await _saveSeenInviteIds();
    }

    _incomingInvites = activeIncoming;
    notifyListeners();
  }

  void _syncChildWatchers() {
    final activeIds = activeChildLinks.map((l) => l.id).toSet();

    // Remove watchers for links no longer active
    final toRemove =
        _childLimitSubs.keys.where((id) => !activeIds.contains(id)).toList();
    for (final id in toRemove) {
      _childLimitSubs.remove(id)?.cancel();
      _childStudySubs.remove(id)?.cancel();
      _limitsByLink.remove(id);
      _studyByLink.remove(id);
    }

    // Add watchers for newly active links
    for (final id in activeIds) {
      if (!_childLimitSubs.containsKey(id)) {
        _childLimitSubs[id] = _db
            .collection('links')
            .doc(id)
            .collection('limits')
            .snapshots()
            .listen((snap) {
          _limitsByLink[id] = snap.docs.map(ParentAppLimit.fromDoc).toList();
          _pushActiveLimitsToShield();
          notifyListeners();
        }, onError: (_) {});
      }
      if (!_childStudySubs.containsKey(id)) {
        _childStudySubs[id] = _db
            .collection('links')
            .doc(id)
            .collection('settings')
            .doc('study')
            .snapshots()
            .listen((doc) {
          _studyByLink[id] = StudySettings.fromDoc(doc);
          _pushActiveLimitsToShield();
          notifyListeners();
        }, onError: (_) {});
      }
    }

    _pushActiveLimitsToShield();
    _updatePersistentNotification();

    if (activeIds.isNotEmpty) {
      syncTodayForActiveLinks();
    } else {
      _needsUsageAccess = false;
    }
  }

  Future<void> _updatePersistentNotification() async {
    final names = activeChildLinks.map((l) => l.parentName).toList();
    if (names.isEmpty) {
      await NotificationService.instance.cancelFamilySharingNotification();
    } else {
      await NotificationService.instance.showFamilySharingNotification(names);
    }
  }

  static const String _parentHasRulesKey = 'pm_parent_has_rules';
  static const String _parentBlockedAppsKey = 'pm_parent_blocked_apps';
  static const String _parentLimitsKey = 'pm_parent_limits';
  static const String _parentSourcesKey = 'pm_parent_sources';
  static const String _parentStudyKey = 'pm_parent_study_schedules';
  static const String _linkPermPrefix = 'pm_link_perm_';

  final Map<String, ChildLinkPermissions> _childPermissions = {};

  ChildLinkPermissions getChildPermissions(String linkId) =>
      _childPermissions[linkId] ?? const ChildLinkPermissions();

  static Future<ChildLinkPermissions> loadChildLinkPermissions(
      String linkId) async {
    final prefs = await SharedPreferences.getInstance();
    return ChildLinkPermissions(
      shareUsage: prefs.getBool('$_linkPermPrefix${linkId}_usage') ?? true,
      shareHabits: prefs.getBool('$_linkPermPrefix${linkId}_habits') ?? true,
      allowLimits: prefs.getBool('$_linkPermPrefix${linkId}_limits') ?? true,
    );
  }

  static Future<void> saveChildLinkPermissions(
    String linkId,
    ChildLinkPermissions perms,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_linkPermPrefix${linkId}_usage', perms.shareUsage);
    await prefs.setBool('$_linkPermPrefix${linkId}_habits', perms.shareHabits);
    await prefs.setBool('$_linkPermPrefix${linkId}_limits', perms.allowLimits);
  }

  Future<void> ensureChildPermissionsLoaded(List<FamilyLink> links) async {
    var changed = false;
    for (final link in links) {
      if (!_childPermissions.containsKey(link.id)) {
        _childPermissions[link.id] = await loadChildLinkPermissions(link.id);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  Future<void> updateChildPermissions(
    FamilyLink link, {
    bool? shareUsage,
    bool? shareHabits,
    bool? allowLimits,
  }) async {
    final current = await loadChildLinkPermissions(link.id);
    final next = current.copyWith(
      shareUsage: shareUsage,
      shareHabits: shareHabits,
      allowLimits: allowLimits,
    );
    _childPermissions[link.id] = next;
    await saveChildLinkPermissions(link.id, next);
    notifyListeners();

    if (allowLimits != null && allowLimits != current.allowLimits) {
      await _pushActiveLimitsToShield();
    }
    if ((shareUsage == true && !current.shareUsage) ||
        (shareHabits == true && !current.shareHabits)) {
      await syncTodayForActiveLinks(forceLinkIds: [link.id]);
    }
  }

  /// Pure helper deciding whether a parent-configured limit has been
  /// acknowledged by the child's device.
  static bool isLimitAppliedByAck(ParentAppLimit limit, LimitsAck? ack) {
    if (ack == null || ack.appliedAt == null) return false;
    final pkgAck = ack.packages[limit.packageName];
    if (limit.updatedAt == null) {
      return pkgAck != null || ack.limitCount > 0;
    }
    if (pkgAck != null && !pkgAck.isBefore(limit.updatedAt!)) {
      return true;
    }
    // If ack contains an explicit entry older than the edit, wait for device.
    if (pkgAck != null) return false;
    return false;
  }

  /// Writes authoritative parent rules into FlutterSharedPreferences so Android
  /// Prefs.kt enforces them immediately in foreground, background Workmanager,
  /// after local syncNativeConfig(), and across process restarts.
  static Future<void> persistParentRulesToPrefs({
    required List<String> hardBlocked,
    required Map<String, Map<String, dynamic>> limits,
    required Map<String, String> parentSources,
    required List<Map<String, dynamic>> studySchedules,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final hasRules = parentSources.isNotEmpty || studySchedules.isNotEmpty;
    await prefs.setBool(_parentHasRulesKey, hasRules);
    await prefs.setString(_parentBlockedAppsKey, jsonEncode(hardBlocked));
    await prefs.setString(_parentLimitsKey, jsonEncode(limits));
    await prefs.setString(_parentSourcesKey, jsonEncode(parentSources));
    await prefs.setString(_parentStudyKey, jsonEncode(studySchedules));
  }

  /// Fetches limits & study settings from Firestore for all active child links,
  /// persists them for native enforcement (even when app is closed inside
  /// Workmanager), and acknowledges application back to Firestore.
  static Future<void> syncAndApplyParentRulesForLinks({
    required FirebaseFirestore db,
    required List<FamilyLink> links,
  }) async {
    final hardBlocked = <String>{};
    final limits = <String, Map<String, dynamic>>{};
    final parentSources = <String, String>{};
    final studySchedules = <Map<String, dynamic>>[];

    final ackPayloads = <String, Map<String, dynamic>>{};

    for (final link in links) {
      final perms = await loadChildLinkPermissions(link.id);
      if (!perms.allowLimits) {
        continue;
      }
      final linkRef = db.collection('links').doc(link.id);
      List<ParentAppLimit> limitDocs = const [];
      StudySettings study = const StudySettings();

      try {
        final limSnap = await linkRef.collection('limits').get();
        limitDocs = limSnap.docs.map(ParentAppLimit.fromDoc).toList();
      } catch (_) {}

      try {
        final studyDoc =
            await linkRef.collection('settings').doc('study').get();
        study = StudySettings.fromDoc(studyDoc);
      } catch (_) {}

      final pkgAckMs = <String, int>{};
      for (final lim in limitDocs) {
        if (lim.blocked) {
          hardBlocked.add(lim.packageName);
        }
        limits[lim.packageName] = {
          'dailyMinutes': lim.dailyMinutes,
          'maxOpens': lim.maxOpens,
          'delaySeconds': 0,
          'breathingEnabled': false,
        };
        parentSources[lim.packageName] = link.parentName;
        pkgAckMs[lim.packageName] =
            (lim.updatedAt ?? DateTime.now()).millisecondsSinceEpoch;
      }

      if (study.enabled && study.blockedPackages.isNotEmpty) {
        studySchedules.add({
          'parentName': link.parentName,
          'enabled': true,
          'start': study.start,
          'end': study.end,
          'blockedPackages': study.blockedPackages,
        });
      }

      ackPayloads[link.id] = {
        'appliedAt': FieldValue.serverTimestamp(),
        'limitCount': limitDocs.length,
        'studyEnabled': study.enabled && study.blockedPackages.isNotEmpty,
        'packages': pkgAckMs,
      };
    }

    await persistParentRulesToPrefs(
      hardBlocked: hardBlocked.toList(),
      limits: limits,
      parentSources: parentSources,
      studySchedules: studySchedules,
    );

    // Best-effort ack write (safe before new Firestore rules are deployed).
    for (final entry in ackPayloads.entries) {
      try {
        await db
            .collection('links')
            .doc(entry.key)
            .collection('acks')
            .doc('limits')
            .set(entry.value);
      } catch (_) {}
    }
  }

  Future<void> _pushActiveLimitsToShield() async {
    final shield = ShieldService.instance;
    final active = activeChildLinks;

    if (active.isEmpty) {
      await persistParentRulesToPrefs(
        hardBlocked: const [],
        limits: const {},
        parentSources: const {},
        studySchedules: const [],
      );
      if (shield.isSupported) {
        await shield.setParentLimitSources({});
        await shield.setStudySchedules([]);
        await shield.syncNativeConfig();
      }
      return;
    }

    final parentHardBlocked = <String>{};
    final parentLimits = <String, Map<String, dynamic>>{};
    final parentSources = <String, String>{};
    final studySchedules = <Map<String, dynamic>>[];

    for (final link in active) {
      final perms = await loadChildLinkPermissions(link.id);
      _childPermissions[link.id] = perms;
      if (!perms.allowLimits) {
        continue;
      }
      final list = _limitsByLink[link.id] ?? const <ParentAppLimit>[];
      final pkgAckMs = <String, int>{};
      for (final lim in list) {
        if (lim.blocked) {
          parentHardBlocked.add(lim.packageName);
        }
        parentLimits[lim.packageName] = {
          'dailyMinutes': lim.dailyMinutes,
          'maxOpens': lim.maxOpens,
          'delaySeconds': 0,
          'breathingEnabled': false,
        };
        parentSources[lim.packageName] = link.parentName;
        pkgAckMs[lim.packageName] =
            (lim.updatedAt ?? DateTime.now()).millisecondsSinceEpoch;
      }

      final study = _studyByLink[link.id];
      if (study != null && study.enabled && study.blockedPackages.isNotEmpty) {
        studySchedules.add({
          'parentName': link.parentName,
          'enabled': true,
          'start': study.start,
          'end': study.end,
          'blockedPackages': study.blockedPackages,
        });
      }

      // Best-effort ack write so parent sees "Applied" immediately.
      try {
        await _db
            .collection('links')
            .doc(link.id)
            .collection('acks')
            .doc('limits')
            .set({
          'appliedAt': FieldValue.serverTimestamp(),
          'limitCount': list.length,
          'studyEnabled': study != null &&
              study.enabled &&
              study.blockedPackages.isNotEmpty,
          'packages': pkgAckMs,
        });
      } catch (_) {}
    }

    // Persist parent rules directly to SharedPreferences so Prefs.kt enforces
    // them reliably even after syncNativeConfig() or process restart.
    await persistParentRulesToPrefs(
      hardBlocked: parentHardBlocked.toList(),
      limits: parentLimits,
      parentSources: parentSources,
      studySchedules: studySchedules,
    );

    if (!shield.isSupported) return;

    // Also push merged config via MethodChannel for instant foreground refresh.
    await shield.setParentLimitSources(parentSources);
    await shield.setStudySchedules(studySchedules);
    await shield.syncNativeConfig();

    final hasRemoteRules =
        parentSources.isNotEmpty || studySchedules.isNotEmpty;
    if (hasRemoteRules &&
        (await shield.hasAllRequiredPermissions() ||
            await shield.hasAccessibilityPermission())) {
      await shield.startShield();
    }
  }

  // ── STEP 2: PARENT INVITE ───────────────────────────────────────────────────

  String _generateCode() {
    final buf = StringBuffer();
    for (int i = 0; i < 8; i++) {
      buf.write(_codeAlphabet[_rng.nextInt(_codeAlphabet.length)]);
    }
    return buf.toString();
  }

  String _currentDisplayName() {
    final user = _auth.currentUser;
    final name = user?.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'Parent';
  }

  static String normalizeUsernameInput(String raw) {
    final trimmed = raw.trim().toLowerCase();
    return trimmed.startsWith('@') ? trimmed.substring(1).trim() : trimmed;
  }

  Future<String?> _verifiedParentUsername(String uid) async {
    final candidate = RivalsService.instance.username?.trim().toLowerCase();
    if (candidate == null ||
        candidate.isEmpty ||
        !RivalsService.isValidUsername(candidate)) {
      return null;
    }
    try {
      final snap = await _db.collection('usernames').doc(candidate).get();
      if (snap.exists && snap.data()?['uid']?.toString() == uid) {
        return candidate;
      }
    } catch (_) {}
    return null;
  }

  Future<FamilyLink?> sendInviteByUsername(String rawUsername) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _setError('Sign in to send a Family Link invite.');
      return null;
    }

    final targetUsername = normalizeUsernameInput(rawUsername);
    if (!RivalsService.isValidUsername(targetUsername)) {
      _setError(
        'Enter an exact PeakMomentum ID (3–20 letters, numbers, or _).',
      );
      return null;
    }

    _setLoading(true);
    _error = null;
    try {
      final unameDoc =
          await _db.collection('usernames').doc(targetUsername).get();
      if (!unameDoc.exists) {
        _setError(
          'No PeakMomentum account found with ID @$targetUsername. Ask them to set their ID in Family Link first.',
        );
        _setLoading(false);
        return null;
      }

      final targetUid = unameDoc.data()?['uid']?.toString() ?? '';
      if (targetUid.isEmpty) {
        _setError('Could not resolve @$targetUsername.');
        _setLoading(false);
        return null;
      }
      if (targetUid == uid) {
        _setError("You can't send a Family Link invite to yourself.");
        _setLoading(false);
        return null;
      }

      // Prevent duplicate active or pending invite to the same account
      final alreadyExists = _parentLinks.any((l) {
        final sameTarget =
            l.childUid == targetUid || l.invitedChildUid == targetUid;
        final isActiveOrLivePending = l.status == FamilyLinkStatus.active ||
            l.status == FamilyLinkStatus.paused ||
            (l.status == FamilyLinkStatus.pending && !l.isExpired);
        return sameTarget && isActiveOrLivePending;
      });
      if (alreadyExists) {
        _setError('You already have a pending or active link with @$targetUsername.');
        _setLoading(false);
        return null;
      }

      final parentName = _currentDisplayName();
      final parentUsername = await _verifiedParentUsername(uid);
      final code = _generateCode();
      final linkRef = _db.collection('links').doc();
      final expiresAt = DateTime.now().add(const Duration(days: 7));
      final expiresTs = Timestamp.fromDate(expiresAt);

      await linkRef.set({
        'parentUid': uid,
        'parentName': parentName,
        'parentUsername': parentUsername,
        'childUid': null,
        'childName': '@$targetUsername',
        'invitedChildUid': targetUid,
        'invitedUsername': targetUsername,
        'status': 'pending',
        'inviteCode': code,
        'expiresAt': expiresTs,
        'acceptedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final created = FamilyLink(
        id: linkRef.id,
        parentUid: uid,
        parentName: parentName,
        parentUsername: parentUsername,
        childUid: null,
        childName: '@$targetUsername',
        invitedChildUid: targetUid,
        invitedUsername: targetUsername,
        status: FamilyLinkStatus.pending,
        inviteCode: code,
        expiresAt: expiresAt,
      );
      _setLoading(false);
      return created;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        _setError('Permission denied by Firestore rules. Please deploy firestore.rules.');
      } else {
        _setError('Could not send invite (${e.code}).');
      }
      _setLoading(false);
      return null;
    } catch (_) {
      _setError('Could not send invite. Check your connection and try again.');
      _setLoading(false);
      return null;
    }
  }

  Future<FamilyLink?> createInvite(String childName) async {
    final uid = _auth.currentUser?.uid;
    final trimmed = childName.trim();
    if (uid == null) {
      _setError('Sign in to create a Family Link invite.');
      return null;
    }
    if (trimmed.isEmpty) {
      _setError('Please enter their name.');
      return null;
    }

    _setLoading(true);
    _error = null;
    try {
      final code = _generateCode();
      final linkRef = _db.collection('links').doc();
      final expiresAt = DateTime.now().add(const Duration(days: 7));
      final expiresTs = Timestamp.fromDate(expiresAt);
      final parentName = _currentDisplayName();

      final batch = _db.batch();
      batch.set(linkRef, {
        'parentUid': uid,
        'parentName': parentName,
        'childUid': null,
        'childName': trimmed,
        'status': 'pending',
        'inviteCode': code,
        'expiresAt': expiresTs,
        'acceptedAt': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('inviteCodes').doc(code), {
        'linkId': linkRef.id,
        'expiresAt': expiresTs,
      });
      await batch.commit();

      final created = FamilyLink(
        id: linkRef.id,
        parentUid: uid,
        parentName: parentName,
        childUid: null,
        childName: trimmed,
        status: FamilyLinkStatus.pending,
        inviteCode: code,
        expiresAt: expiresAt,
      );
      _setLoading(false);
      return created;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        _setError('Permission denied by Firestore rules. Please deploy firestore.rules.');
      } else {
        _setError('Could not create invite (${e.code}).');
      }
      _setLoading(false);
      return null;
    } catch (e) {
      _setError('Could not create invite. Check your connection and try again.');
      _setLoading(false);
      return null;
    }
  }

  String buildInviteMessage(FamilyLink link) {
    return 'Hi ${link.childName}, ${link.parentName} wants to see your phone '
        'usage and study progress in PeakMomentum Family Link. You decide: '
        'open PeakMomentum > Settings > Parent Dashboard & Child Pairing > '
        'Join with code and enter ${link.formattedCode}. Nothing is shared until you tap Allow.';
  }

  Future<bool> cancelInvite(FamilyLink link) async {
    _setLoading(true);
    _error = null;
    try {
      await _db.collection('links').doc(link.id).update({'status': 'ended'});
      if (link.inviteCode.isNotEmpty) {
        try {
          await _db.collection('inviteCodes').doc(link.inviteCode).delete();
        } catch (_) {}
      }
      _setLoading(false);
      return true;
    } catch (_) {
      _setError('Could not cancel invite.');
      _setLoading(false);
      return false;
    }
  }

  Future<FamilyLink?> recreateInvite(FamilyLink oldLink) async {
    await cancelInvite(oldLink);
    if (oldLink.isDirectInvite &&
        oldLink.invitedUsername != null &&
        oldLink.invitedUsername!.isNotEmpty) {
      return sendInviteByUsername(oldLink.invitedUsername!);
    }
    return createInvite(oldLink.childName);
  }

  // ── STEP 3: CHILD JOIN & CONSENT ────────────────────────────────────────────

  Future<FamilyLink?> lookupInvite(String rawCode) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _setError('Sign in first to join Family Link.');
      return null;
    }
    final code = normalizeInviteCode(rawCode);
    if (code.length != 8) {
      _setError('Enter the 8-character invite code (e.g. ABCD-2345).');
      return null;
    }

    _setLoading(true);
    _error = null;
    try {
      final codeDoc = await _db.collection('inviteCodes').doc(code).get();
      if (!codeDoc.exists) {
        _setError('Invite code not found.');
        _setLoading(false);
        return null;
      }

      final codeData = codeDoc.data() ?? const <String, dynamic>{};
      final exp = (codeData['expiresAt'] as Timestamp?)?.toDate();
      if (exp != null && DateTime.now().isAfter(exp)) {
        _setError('This invite has expired. Ask for a new code.');
        _setLoading(false);
        return null;
      }

      final linkId = codeData['linkId'] as String? ?? '';
      if (linkId.isEmpty) {
        _setError('Invite is invalid.');
        _setLoading(false);
        return null;
      }

      final linkDoc = await _db.collection('links').doc(linkId).get();
      if (!linkDoc.exists) {
        _setError('Invite no longer exists.');
        _setLoading(false);
        return null;
      }

      final link = FamilyLink.fromDoc(linkDoc);
      if (link.parentUid == uid) {
        _setError("You can't accept your own invite.");
        _setLoading(false);
        return null;
      }
      if (link.status != FamilyLinkStatus.pending || link.childUid != null) {
        _setError('This invite has already been used or cancelled.');
        _setLoading(false);
        return null;
      }
      if (link.isExpired) {
        _setError('This invite has expired. Ask for a new code.');
        _setLoading(false);
        return null;
      }

      _setLoading(false);
      return link;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        _setError('Invite code not found or expired.');
      } else {
        _setError('Could not verify invite code (${e.code}).');
      }
      _setLoading(false);
      return null;
    } catch (_) {
      _setError('Could not verify invite code. Check your connection.');
      _setLoading(false);
      return null;
    }
  }

  Future<bool> respondToInvite(FamilyLink link, {required bool allow}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _setError('Sign in required.');
      return false;
    }
    if (link.parentUid == uid) {
      _setError("You can't accept your own invite.");
      return false;
    }

    _setLoading(true);
    _error = null;
    try {
      await _db.collection('links').doc(link.id).update({
        'childUid': uid,
        'status': allow ? 'active' : 'declined',
        'acceptedAt': allow ? FieldValue.serverTimestamp() : null,
      });

      await NotificationService.instance.cancelFamilyInviteNotification(link.id);

      if (link.inviteCode.isNotEmpty) {
        try {
          await _db.collection('inviteCodes').doc(link.inviteCode).delete();
        } catch (_) {}
      }

      if (allow) {
        await _ensurePeriodicSyncScheduled(true);
        await syncTodayForActiveLinks(forceLinkIds: [link.id]);
      }

      _setLoading(false);
      return true;
    } catch (_) {
      _setError('Could not update invite response. Try again.');
      _setLoading(false);
      return false;
    }
  }

  // ── STEP 4: CHILD SWITCH & LEAVE ────────────────────────────────────────────

  Future<bool> toggleSharing(FamilyLink link, bool active) async {
    _error = null;
    try {
      await _db.collection('links').doc(link.id).update({
        'status': active ? 'active' : 'paused',
      });
      if (active) {
        await syncTodayForActiveLinks(forceLinkIds: [link.id]);
      }
      return true;
    } catch (_) {
      _setError('Could not update sharing status.');
      notifyListeners();
      return false;
    }
  }

  Future<bool> stopSharingAndLeave(FamilyLink link) async {
    _setLoading(true);
    _error = null;
    try {
      final linkRef = _db.collection('links').doc(link.id);
      await linkRef.update({'status': 'ended'});

      // Delete all usage, progress, limits, and settings docs of that link
      for (final sub in ['usage', 'progress', 'limits', 'settings']) {
        final snap = await linkRef.collection(sub).get();
        if (snap.docs.isNotEmpty) {
          final batch = _db.batch();
          for (final doc in snap.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
        }
      }

      _limitsByLink.remove(link.id);
      _studyByLink.remove(link.id);
      await _pushActiveLimitsToShield();
      await _updatePersistentNotification();
      _setLoading(false);
      return true;
    } catch (_) {
      _setError('Could not stop sharing. Try again when online.');
      _setLoading(false);
      return false;
    }
  }

  // ── STEP 5: COLLECT & UPLOAD (ONLY WHILE ACTIVE) ────────────────────────────

  Future<void> syncTodayForActiveLinks({List<String>? forceLinkIds}) async {
    final ids = forceLinkIds ?? activeChildLinks.map((l) => l.id).toList();
    if (ids.isEmpty) return;

    if (ShieldService.instance.isSupported) {
      final hasUsage = await ShieldService.instance.hasUsageAccess();
      if (_needsUsageAccess != !hasUsage) {
        _needsUsageAccess = !hasUsage;
        notifyListeners();
      }
    }

    await uploadTodaySnapshotForLinks(db: _db, linkIds: ids);
  }

  static Future<void> uploadTodaySnapshotForLinks({
    required FirebaseFirestore db,
    required List<String> linkIds,
  }) async {
    if (linkIds.isEmpty) return;
    final now = DateTime.now();
    final dateKey = todayDateKey(now);

    Map<String, dynamic> usageSummary = const {};
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final hasUsage = await ShieldService.instance.hasUsageAccess();
        if (hasUsage) {
          usageSummary = await ShieldService.instance.getUsageSummary(now);
        }
      } on MissingPluginException {
        usageSummary = const {};
      } catch (_) {
        usageSummary = const {};
      }
    }

    final habits = await HabitStorageService.loadHabits();
    final streak = await HabitStorageService.recalculateStreak();
    final bestStreak = await HabitStorageService.loadBestStreak();
    final focus = await FocusStorage.loadToday();

    final habitsDone = habits.where((h) => h.done).length;
    final habitsTotal = habits.length;
    final pct = habitsTotal == 0 ? 0 : ((habitsDone / habitsTotal) * 100).round();
    final habitChecks =
        habits.map((h) => {'name': h.name, 'done': h.done}).toList();

    final cutoffKey =
        todayDateKey(now.subtract(const Duration(days: _retentionDays)));

    for (final linkId in linkIds) {
      final perms = await loadChildLinkPermissions(linkId);
      final linkRef = db.collection('links').doc(linkId);

      if (perms.shareUsage && usageSummary.isNotEmpty) {
        await linkRef.collection('usage').doc(dateKey).set({
          'totalScreenMinutes':
              (usageSummary['totalScreenMinutes'] as num?)?.toInt() ?? 0,
          'pickups': (usageSummary['pickups'] as num?)?.toInt() ?? 0,
          'hourly': usageSummary['hourly'] ?? List.filled(24, 0),
          'lateNightMinutes':
              (usageSummary['lateNightMinutes'] as num?)?.toInt() ?? 0,
          'categories': usageSummary['categories'] ??
              {
                'social': 0,
                'video': 0,
                'game': 0,
                'audio': 0,
                'productivity': 0,
                'other': 0,
              },
          'apps': usageSummary['apps'] ?? const [],
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (perms.shareHabits) {
        await linkRef.collection('progress').doc(dateKey).set({
          'streak': streak,
          'bestStreak': bestStreak,
          'habitsDone': habitsDone,
          'habitsTotal': habitsTotal,
          'pct': pct,
          'focusMins': focus.minutes,
          'habits': habitChecks,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Prune usage and progress docs older than 30 days
      await _pruneOldDocs(linkRef.collection('usage'), cutoffKey);
      await _pruneOldDocs(linkRef.collection('progress'), cutoffKey);
    }
  }

  static Future<void> _pruneOldDocs(
    CollectionReference<Map<String, dynamic>> col,
    String cutoffDateKey,
  ) async {
    try {
      final oldSnap = await col
          .where(FieldPath.documentId, isLessThan: cutoffDateKey)
          .limit(30)
          .get();
      for (final doc in oldSnap.docs) {
        await doc.reference.delete();
      }
    } catch (_) {}
  }

  // ── STEP 6: PARENT READ & LIMIT MANAGEMENT ──────────────────────────────────

  Stream<FamilyLink?> watchLink(String linkId) {
    return _db
        .collection('links')
        .doc(linkId)
        .snapshots()
        .map((doc) => doc.exists ? FamilyLink.fromDoc(doc) : null);
  }

  Stream<DailyUsage?> watchUsageForDate(String linkId, String dateKey) {
    return _db
        .collection('links')
        .doc(linkId)
        .collection('usage')
        .doc(dateKey)
        .snapshots()
        .map((doc) => doc.exists ? DailyUsage.fromDoc(doc) : null);
  }

  Stream<List<DailyUsage>> watchUsageWindow(String linkId, {int days = 7}) {
    final startKey =
        todayDateKey(DateTime.now().subtract(Duration(days: days - 1)));
    return _db
        .collection('links')
        .doc(linkId)
        .collection('usage')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
        .snapshots()
        .map((snap) => snap.docs.map(DailyUsage.fromDoc).toList());
  }

  Stream<DailyProgress?> watchProgressForDate(String linkId, String dateKey) {
    return _db
        .collection('links')
        .doc(linkId)
        .collection('progress')
        .doc(dateKey)
        .snapshots()
        .map((doc) => doc.exists ? DailyProgress.fromDoc(doc) : null);
  }

  Stream<List<DailyProgress>> watchProgressWindow(String linkId,
      {int days = 7}) {
    final startKey =
        todayDateKey(DateTime.now().subtract(Duration(days: days - 1)));
    return _db
        .collection('links')
        .doc(linkId)
        .collection('progress')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: startKey)
        .snapshots()
        .map((snap) => snap.docs.map(DailyProgress.fromDoc).toList());
  }

  Stream<List<ParentAppLimit>> watchLimits(String linkId) {
    return _db
        .collection('links')
        .doc(linkId)
        .collection('limits')
        .snapshots()
        .map((snap) => snap.docs.map(ParentAppLimit.fromDoc).toList());
  }

  Stream<StudySettings> watchStudySettings(String linkId) {
    return _db
        .collection('links')
        .doc(linkId)
        .collection('settings')
        .doc('study')
        .snapshots()
        .map(StudySettings.fromDoc);
  }

  Stream<LimitsAck?> watchLimitsAck(String linkId) {
    return _db
        .collection('links')
        .doc(linkId)
        .collection('acks')
        .doc('limits')
        .snapshots()
        .map<LimitsAck?>((doc) => doc.exists ? LimitsAck.fromDoc(doc) : null)
        .handleError((_) {});
  }

  Future<bool> setChildAppLimit(
    String linkId,
    String packageName, {
    required int dailyMinutes,
    required int maxOpens,
    required bool blocked,
  }) async {
    _error = null;
    try {
      await _db
          .collection('links')
          .doc(linkId)
          .collection('limits')
          .doc(packageName)
          .set({
        'dailyMinutes': dailyMinutes,
        'maxOpens': maxOpens,
        'blocked': blocked,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      _setError('Could not save app limit. Link must be active.');
      return false;
    }
  }

  Future<bool> deleteChildAppLimit(String linkId, String packageName) async {
    _error = null;
    try {
      await _db
          .collection('links')
          .doc(linkId)
          .collection('limits')
          .doc(packageName)
          .delete();
      return true;
    } catch (_) {
      _setError('Could not remove app limit.');
      return false;
    }
  }

  Future<bool> setStudySettings(String linkId, StudySettings settings) async {
    _error = null;
    try {
      await _db
          .collection('links')
          .doc(linkId)
          .collection('settings')
          .doc('study')
          .set(settings.toMap());
      return true;
    } catch (_) {
      _setError('Could not save study hours. Link must be active.');
      return false;
    }
  }

  void _clearLinkSubscriptions() {
    _parentLinksSub?.cancel();
    _parentLinksSub = null;
    _childLinksSub?.cancel();
    _childLinksSub = null;
    _incomingInvitesSub?.cancel();
    _incomingInvitesSub = null;
    for (final s in _childLimitSubs.values) {
      s.cancel();
    }
    _childLimitSubs.clear();
    for (final s in _childStudySubs.values) {
      s.cancel();
    }
    _childStudySubs.clear();
    _limitsByLink.clear();
    _studyByLink.clear();
  }

  void _resetState() {
    _clearLinkSubscriptions();
    for (final inv in _incomingInvites) {
      NotificationService.instance.cancelFamilyInviteNotification(inv.id);
    }
    _parentLinks = [];
    _childLinks = [];
    _incomingInvites = [];
    _needsUsageAccess = false;
    _isLoading = false;
    _error = null;
    _pushActiveLimitsToShield();
    _updatePersistentNotification();
    _ensurePeriodicSyncScheduled(false);
    notifyListeners();
  }

  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _setError(String msg) {
    _error = msg;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSub?.cancel();
    _clearLinkSubscriptions();
    super.dispose();
  }
}
