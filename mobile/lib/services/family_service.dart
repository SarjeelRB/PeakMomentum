import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'habit_storage_service.dart';
import 'shield_service.dart';

class FamilyPermissions {
  final bool allowTracking;
  final bool allowRemoteLimits;

  const FamilyPermissions({
    this.allowTracking = false,
    this.allowRemoteLimits = false,
  });

  factory FamilyPermissions.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const FamilyPermissions();
    return FamilyPermissions(
      allowTracking: map['allowTracking'] == true,
      allowRemoteLimits: map['allowRemoteLimits'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
        'allowTracking': allowTracking,
        'allowRemoteLimits': allowRemoteLimits,
      };

  FamilyPermissions copyWith({
    bool? allowTracking,
    bool? allowRemoteLimits,
  }) {
    return FamilyPermissions(
      allowTracking: allowTracking ?? this.allowTracking,
      allowRemoteLimits: allowRemoteLimits ?? this.allowRemoteLimits,
    );
  }
}

class FamilyMember {
  final String uid;
  final String role; // 'parent' | 'child'
  final String displayName;
  final DateTime? joinedAt;
  final String? inviteCode;
  final FamilyPermissions permissions;

  const FamilyMember({
    required this.uid,
    required this.role,
    required this.displayName,
    this.joinedAt,
    this.inviteCode,
    this.permissions = const FamilyPermissions(),
  });

  factory FamilyMember.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final ts = data['joinedAt'];
    return FamilyMember(
      uid: doc.id,
      role: data['role'] as String? ?? 'child',
      displayName: data['displayName'] as String? ?? 'Member',
      joinedAt: ts is Timestamp ? ts.toDate() : null,
      inviteCode: data['inviteCode'] as String?,
      permissions: FamilyPermissions.fromMap(
        data['permissions'] is Map
            ? Map<String, dynamic>.from(data['permissions'] as Map)
            : null,
      ),
    );
  }
}

class ChildDailyStats {
  final String date;
  final int streak;
  final int habitsDone;
  final int habitsTotal;
  final int focusMins;
  final int blockedAttempts;
  final DateTime? updatedAt;

  const ChildDailyStats({
    required this.date,
    this.streak = 0,
    this.habitsDone = 0,
    this.habitsTotal = 0,
    this.focusMins = 0,
    this.blockedAttempts = 0,
    this.updatedAt,
  });

  factory ChildDailyStats.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final ts = data['updatedAt'];
    return ChildDailyStats(
      date: doc.id,
      streak: (data['streak'] as num?)?.toInt() ?? 0,
      habitsDone: (data['habitsDone'] as num?)?.toInt() ?? 0,
      habitsTotal: (data['habitsTotal'] as num?)?.toInt() ?? 0,
      focusMins: (data['focusMins'] as num?)?.toInt() ?? 0,
      blockedAttempts: (data['blockedAttempts'] as num?)?.toInt() ?? 0,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class ChildAppLimit {
  final String packageName;
  final int dailyMinutes;
  final int maxOpens;
  final bool blocked;
  final DateTime? updatedAt;

  const ChildAppLimit({
    required this.packageName,
    this.dailyMinutes = 0,
    this.maxOpens = 0,
    this.blocked = false,
    this.updatedAt,
  });

  factory ChildAppLimit.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final ts = data['updatedAt'];
    return ChildAppLimit(
      packageName: doc.id,
      dailyMinutes: (data['dailyMinutes'] as num?)?.toInt() ?? 0,
      maxOpens: (data['maxOpens'] as num?)?.toInt() ?? 0,
      blocked: data['blocked'] == true,
      updatedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}

class FamilyInvite {
  final String code;
  final String familyId;
  final String createdBy;
  final DateTime expiresAt;
  final bool used;
  final String? usedBy;

  const FamilyInvite({
    required this.code,
    required this.familyId,
    required this.createdBy,
    required this.expiresAt,
    required this.used,
    this.usedBy,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  factory FamilyInvite.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final exp = data['expiresAt'];
    return FamilyInvite(
      code: doc.id,
      familyId: data['familyId'] as String? ?? '',
      createdBy: data['createdBy'] as String? ?? '',
      expiresAt: exp is Timestamp
          ? exp.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
      used: data['used'] == true,
      usedBy: data['usedBy'] as String?,
    );
  }
}

class FamilyService extends ChangeNotifier {
  static final FamilyService instance = FamilyService._();
  FamilyService._();

  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const String _cacheFamilyIdKey = 'pm_family_id';
  static const String _cacheRoleKey = 'pm_family_role';
  static const String _cacheAllowTrackingKey = 'pm_family_allow_tracking';
  static const String _cacheAllowLimitsKey = 'pm_family_allow_limits';
  static const String _pendingLimitsKey = 'pm_pending_remote_limits';

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  String? _familyId;
  String? _role; // 'parent' | 'child'
  String? _ownerUid;
  FamilyPermissions _myPermissions = const FamilyPermissions();
  FamilyInvite? _latestInvite;
  List<FamilyMember> _members = [];
  final Map<String, ChildDailyStats?> _childStats = {};
  final Map<String, List<ChildAppLimit>> _childLimits = {};
  bool _isLoading = false;
  String? _error;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _familySub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _myMemberSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _membersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _myLimitsSub;
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _childStatsSubs = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _childLimitsSubs = {};

  String? get familyId => _familyId;
  String? get role => _role;
  String? get ownerUid => _ownerUid;
  bool get isInFamily => _familyId != null && _familyId!.isNotEmpty;
  bool get isParent => isInFamily && _role == 'parent';
  bool get isChildLinked => isInFamily && _role == 'child';
  FamilyPermissions get myPermissions => _myPermissions;
  FamilyInvite? get latestInvite => _latestInvite;
  List<FamilyMember> get children =>
      _members.where((m) => m.role == 'child').toList();
  List<FamilyMember> get members => List.unmodifiable(_members);
  bool get isLoading => _isLoading;
  String? get error => _error;

  ChildDailyStats? statsForChild(String childUid) => _childStats[childUid];
  List<ChildAppLimit> limitsForChild(String childUid) =>
      _childLimits[childUid] ?? const [];

  static String todayKey() => DateTime.now().toIso8601String().substring(0, 10);

  String _currentDisplayName() {
    final user = _auth.currentUser;
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = user?.email?.trim();
    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }
    return 'Member';
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _familyId = prefs.getString(_cacheFamilyIdKey);
    _role = prefs.getString(_cacheRoleKey);
    _myPermissions = FamilyPermissions(
      allowTracking: prefs.getBool(_cacheAllowTrackingKey) ?? false,
      allowRemoteLimits: prefs.getBool(_cacheAllowLimitsKey) ?? false,
    );

    _auth.authStateChanges().listen((user) {
      if (user == null) {
        _resetLocalAndSubscriptions();
      } else {
        _startUserListener(user.uid);
      }
    });

    final current = _auth.currentUser;
    if (current != null) {
      _startUserListener(current.uid);
    }
    notifyListeners();
  }

  Future<void> _persistCache() async {
    final prefs = await SharedPreferences.getInstance();
    if (_familyId != null && _familyId!.isNotEmpty) {
      await prefs.setString(_cacheFamilyIdKey, _familyId!);
    } else {
      await prefs.remove(_cacheFamilyIdKey);
    }
    if (_role != null && _role!.isNotEmpty) {
      await prefs.setString(_cacheRoleKey, _role!);
    } else {
      await prefs.remove(_cacheRoleKey);
    }
    await prefs.setBool(_cacheAllowTrackingKey, _myPermissions.allowTracking);
    await prefs.setBool(_cacheAllowLimitsKey, _myPermissions.allowRemoteLimits);
  }

  void _startUserListener(String uid) {
    _userSub?.cancel();
    _userSub = _db.collection('users').doc(uid).snapshots().listen(
      (snap) async {
        final data = snap.data();
        final fid = data?['familyId'] as String?;
        final role = data?['role'] as String?;

        final changed = fid != _familyId || role != _role;
        _familyId = (fid != null && fid.isNotEmpty) ? fid : null;
        _role = (role != null && role.isNotEmpty) ? role : null;
        await _persistCache();

        if (_familyId == null) {
          _clearFamilySubscriptions();
          _members = [];
          _childStats.clear();
          _childLimits.clear();
          _latestInvite = null;
          _ownerUid = null;
          _myPermissions = const FamilyPermissions();
          notifyListeners();
          return;
        }

        if (changed || _myMemberSub == null) {
          _startFamilyListeners(_familyId!, uid);
        }
        notifyListeners();
      },
      onError: (e) {
        _error = 'Unable to sync family status.';
        notifyListeners();
      },
    );
  }

  void _startFamilyListeners(String fid, String uid) {
    _clearFamilySubscriptions();

    _familySub = _db.collection('families').doc(fid).snapshots().listen(
      (doc) {
        _ownerUid = doc.data()?['ownerUid'] as String?;
        notifyListeners();
      },
      onError: (_) {},
    );

    _myMemberSub = _db
        .collection('families')
        .doc(fid)
        .collection('members')
        .doc(uid)
        .snapshots()
        .listen(
      (doc) async {
        if (!doc.exists) return;
        final member = FamilyMember.fromDoc(doc);
        _role = member.role;
        _myPermissions = member.permissions;
        await _persistCache();

        if (member.role == 'child') {
          if (member.permissions.allowTracking) {
            await syncChildStatsIfAllowed();
          }
          if (member.permissions.allowRemoteLimits) {
            _startChildRemoteLimitsListener(fid, uid);
          } else {
            await _stopChildRemoteLimitsListener();
          }
        }
        notifyListeners();
      },
      onError: (_) {},
    );

    if (_role == 'parent') {
      _membersSub = _db
          .collection('families')
          .doc(fid)
          .collection('members')
          .snapshots()
          .listen(
        (snap) {
          _members = snap.docs.map(FamilyMember.fromDoc).toList();
          _syncParentChildListeners(fid);
          notifyListeners();
        },
        onError: (_) {
          _error = 'Failed to load family members.';
          notifyListeners();
        },
      );
    }
  }

  void _syncParentChildListeners(String fid) {
    final activeChildIds = children.map((c) => c.uid).toSet();

    for (final uid in _childStatsSubs.keys.toList()) {
      if (!activeChildIds.contains(uid)) {
        _childStatsSubs.remove(uid)?.cancel();
        _childStats.remove(uid);
      }
    }
    for (final uid in _childLimitsSubs.keys.toList()) {
      if (!activeChildIds.contains(uid)) {
        _childLimitsSubs.remove(uid)?.cancel();
        _childLimits.remove(uid);
      }
    }

    final today = todayKey();
    for (final child in children) {
      if (child.permissions.allowTracking) {
        if (!_childStatsSubs.containsKey(child.uid)) {
          _childStatsSubs[child.uid] = _db
              .collection('families')
              .doc(fid)
              .collection('members')
              .doc(child.uid)
              .collection('stats')
              .doc(today)
              .snapshots()
              .listen(
            (doc) {
              _childStats[child.uid] =
                  doc.exists ? ChildDailyStats.fromDoc(doc) : null;
              notifyListeners();
            },
            onError: (_) {
              _childStats[child.uid] = null;
              notifyListeners();
            },
          );
        }
      } else {
        _childStatsSubs.remove(child.uid)?.cancel();
        _childStats.remove(child.uid);
      }

      if (child.permissions.allowRemoteLimits) {
        if (!_childLimitsSubs.containsKey(child.uid)) {
          _childLimitsSubs[child.uid] = _db
              .collection('families')
              .doc(fid)
              .collection('members')
              .doc(child.uid)
              .collection('limits')
              .snapshots()
              .listen(
            (snap) {
              _childLimits[child.uid] =
                  snap.docs.map(ChildAppLimit.fromDoc).toList();
              notifyListeners();
            },
            onError: (_) {
              _childLimits[child.uid] = const [];
              notifyListeners();
            },
          );
        }
      } else {
        _childLimitsSubs.remove(child.uid)?.cancel();
        _childLimits.remove(child.uid);
      }
    }
  }

  void _startChildRemoteLimitsListener(String fid, String uid) {
    _myLimitsSub?.cancel();
    _myLimitsSub = _db
        .collection('families')
        .doc(fid)
        .collection('members')
        .doc(uid)
        .collection('limits')
        .snapshots()
        .listen(
      (snap) async {
        final limits = snap.docs.map(ChildAppLimit.fromDoc).toList();
        await _applyOrQueueRemoteLimits(limits);
      },
      onError: (_) {},
    );
  }

  Future<void> _stopChildRemoteLimitsListener() async {
    _myLimitsSub?.cancel();
    _myLimitsSub = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingLimitsKey);
  }

  Future<void> _applyOrQueueRemoteLimits(List<ChildAppLimit> limits) async {
    final blockedPackages = <String>[];
    final limitMap = <String, Map<String, dynamic>>{};

    for (final item in limits) {
      if (item.blocked) {
        blockedPackages.add(item.packageName);
      }
      if (item.dailyMinutes > 0 || item.maxOpens > 0) {
        limitMap[item.packageName] = {
          'dailyMinutes': item.dailyMinutes,
          'maxOpens': item.maxOpens,
          'delaySeconds': 0,
          'sessionMinutes': 0,
        };
      }
    }

    final shield = ShieldService.instance;
    final ready = shield.isSupported && await shield.hasAllRequiredPermissions();
    if (!ready) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _pendingLimitsKey,
        jsonEncode({
          'blocked': blockedPackages,
          'limits': limitMap,
        }),
      );
      return;
    }

    await shield.setBlockedApps(blockedPackages);
    await shield.setLimits(limitMap);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingLimitsKey);
  }

  Future<void> applyPendingRemoteLimitsIfReady() async {
    if (!isChildLinked || !_myPermissions.allowRemoteLimits) return;
    final shield = ShieldService.instance;
    if (!shield.isSupported || !await shield.hasAllRequiredPermissions()) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingLimitsKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final blocked = (decoded['blocked'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      final rawLimits = decoded['limits'] as Map<String, dynamic>? ?? {};
      final limitMap = <String, Map<String, dynamic>>{};
      rawLimits.forEach((k, v) {
        if (v is Map) {
          limitMap[k] = Map<String, dynamic>.from(v);
        }
      });
      await shield.setBlockedApps(blocked);
      await shield.setLimits(limitMap);
      await prefs.remove(_pendingLimitsKey);
    } catch (_) {}
  }

  Future<void> syncChildStatsIfAllowed() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || !isChildLinked || !_myPermissions.allowTracking) return;
    final fid = _familyId;
    if (fid == null) return;

    try {
      final habits = await HabitStorageService.loadHabits();
      final streak = await HabitStorageService.loadStreak();
      final focusToday = await FocusStorage.loadToday();
      final doneCount = habits.where((h) => h.done).length;
      final blockedAttempts = ShieldService.instance.blockedAttempts;

      await _db
          .collection('families')
          .doc(fid)
          .collection('members')
          .doc(uid)
          .collection('stats')
          .doc(todayKey())
          .set({
        'streak': streak,
        'habitsDone': doneCount,
        'habitsTotal': habits.length,
        'focusMins': focusToday.minutes,
        'blockedAttempts': blockedAttempts,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> onAppResumed() async {
    await syncChildStatsIfAllowed();
    await applyPendingRemoteLimitsIfReady();
  }

  String _generateCode() {
    final rng = Random.secure();
    return List.generate(
      8,
      (_) => _alphabet[rng.nextInt(_alphabet.length)],
    ).join();
  }

  Future<bool> createFamily() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _error = 'Please sign in first.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final familyRef = _db.collection('families').doc();
      final fid = familyRef.id;
      final batch = _db.batch();

      batch.set(familyRef, {
        'ownerUid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(familyRef.collection('members').doc(uid), {
        'role': 'parent',
        'displayName': _currentDisplayName(),
        'joinedAt': FieldValue.serverTimestamp(),
        'permissions': const FamilyPermissions().toMap(),
      });

      batch.set(
        _db.collection('users').doc(uid),
        {
          'role': 'parent',
          'familyId': fid,
        },
        SetOptions(merge: true),
      );

      await batch.commit();
      _familyId = fid;
      _role = 'parent';
      _ownerUid = uid;
      await _persistCache();
      _startFamilyListeners(fid, uid);
      return true;
    } catch (e) {
      _error = 'Could not create family. Check your connection and try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<FamilyInvite?> generateInvite() async {
    final uid = _auth.currentUser?.uid;
    final fid = _familyId;
    if (uid == null || fid == null || !isParent) {
      _error = 'Only a family parent can generate an invite.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final code = _generateCode();
      final expiresAt = DateTime.now().add(const Duration(hours: 24));

      await _db.collection('invites').doc(code).set({
        'familyId': fid,
        'createdBy': uid,
        'expiresAt': Timestamp.fromDate(expiresAt),
        'used': false,
        'usedBy': null,
      });

      _latestInvite = FamilyInvite(
        code: code,
        familyId: fid,
        createdBy: uid,
        expiresAt: expiresAt,
        used: false,
      );
      return _latestInvite;
    } catch (_) {
      _error = 'Failed to generate invite code.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<FamilyInvite?> lookupInvite(String rawCode) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _error = 'Please sign in first.';
      notifyListeners();
      return null;
    }

    final code = rawCode.trim().toUpperCase();
    if (code.length != 8) {
      _error = 'Enter the 8-character invite code.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final doc = await _db.collection('invites').doc(code).get();
      if (!doc.exists) {
        _error = 'Invite code not found.';
        return null;
      }
      final invite = FamilyInvite.fromDoc(doc);
      if (invite.used) {
        _error = 'This invite code has already been used.';
        return null;
      }
      if (invite.isExpired) {
        _error = 'This invite code has expired.';
        return null;
      }
      return invite;
    } catch (_) {
      _error = 'Unable to verify invite code. Check your connection.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> joinFamily({
    required FamilyInvite invite,
    required bool allowTracking,
    required bool allowRemoteLimits,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _error = 'Please sign in first.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final perms = FamilyPermissions(
        allowTracking: allowTracking,
        allowRemoteLimits: allowRemoteLimits,
      );
      final batch = _db.batch();

      batch.update(_db.collection('invites').doc(invite.code), {
        'used': true,
        'usedBy': uid,
      });

      batch.set(
        _db
            .collection('families')
            .doc(invite.familyId)
            .collection('members')
            .doc(uid),
        {
          'role': 'child',
          'displayName': _currentDisplayName(),
          'joinedAt': FieldValue.serverTimestamp(),
          'inviteCode': invite.code,
          'permissions': perms.toMap(),
        },
      );

      batch.set(
        _db.collection('users').doc(uid),
        {
          'role': 'child',
          'familyId': invite.familyId,
        },
        SetOptions(merge: true),
      );

      await batch.commit();
      _familyId = invite.familyId;
      _role = 'child';
      _myPermissions = perms;
      await _persistCache();
      _startFamilyListeners(invite.familyId, uid);
      if (allowTracking) {
        await syncChildStatsIfAllowed();
      }
      return true;
    } catch (_) {
      _error = 'Could not join family. The invite may have expired or been used.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateChildPermissions({
    bool? allowTracking,
    bool? allowRemoteLimits,
  }) async {
    final uid = _auth.currentUser?.uid;
    final fid = _familyId;
    if (uid == null || fid == null) return false;

    final next = _myPermissions.copyWith(
      allowTracking: allowTracking,
      allowRemoteLimits: allowRemoteLimits,
    );

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _db
          .collection('families')
          .doc(fid)
          .collection('members')
          .doc(uid)
          .update({'permissions': next.toMap()});
      _myPermissions = next;
      await _persistCache();
      if (next.allowTracking) {
        await syncChildStatsIfAllowed();
      }
      if (next.allowRemoteLimits) {
        _startChildRemoteLimitsListener(fid, uid);
      } else {
        await _stopChildRemoteLimitsListener();
      }
      return true;
    } catch (_) {
      _error = 'Failed to update privacy settings.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> setChildLimit({
    required String childUid,
    required String packageName,
    required int dailyMinutes,
    required int maxOpens,
    required bool blocked,
  }) async {
    final fid = _familyId;
    final pkg = packageName.trim();
    if (fid == null || !isParent || pkg.isEmpty) return false;

    _error = null;
    try {
      await _db
          .collection('families')
          .doc(fid)
          .collection('members')
          .doc(childUid)
          .collection('limits')
          .doc(pkg)
          .set({
        'dailyMinutes': dailyMinutes,
        'maxOpens': maxOpens,
        'blocked': blocked,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      _error = 'Failed to save limit. Check permissions or connection.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteChildLimit({
    required String childUid,
    required String packageName,
  }) async {
    final fid = _familyId;
    if (fid == null || !isParent) return false;
    try {
      await _db
          .collection('families')
          .doc(fid)
          .collection('members')
          .doc(childUid)
          .collection('limits')
          .doc(packageName)
          .delete();
      return true;
    } catch (_) {
      _error = 'Failed to remove limit.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> leaveFamily() async {
    final uid = _auth.currentUser?.uid;
    final fid = _familyId;
    if (uid == null || fid == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final batch = _db.batch();
      batch.delete(
        _db.collection('families').doc(fid).collection('members').doc(uid),
      );
      batch.set(
        _db.collection('users').doc(uid),
        {
          'role': FieldValue.delete(),
          'familyId': FieldValue.delete(),
        },
        SetOptions(merge: true),
      );
      await batch.commit();

      _clearFamilySubscriptions();
      _familyId = null;
      _role = null;
      _ownerUid = null;
      _members = [];
      _childStats.clear();
      _childLimits.clear();
      _latestInvite = null;
      _myPermissions = const FamilyPermissions();
      await _persistCache();
      await _stopChildRemoteLimitsListener();
      return true;
    } catch (_) {
      _error = 'Could not leave family. Try again when online.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _clearFamilySubscriptions() {
    _familySub?.cancel();
    _familySub = null;
    _myMemberSub?.cancel();
    _myMemberSub = null;
    _membersSub?.cancel();
    _membersSub = null;
    _myLimitsSub?.cancel();
    _myLimitsSub = null;
    for (final sub in _childStatsSubs.values) {
      sub.cancel();
    }
    _childStatsSubs.clear();
    for (final sub in _childLimitsSubs.values) {
      sub.cancel();
    }
    _childLimitsSubs.clear();
  }

  void _resetLocalAndSubscriptions() {
    _userSub?.cancel();
    _userSub = null;
    _clearFamilySubscriptions();
    _familyId = null;
    _role = null;
    _ownerUid = null;
    _members = [];
    _childStats.clear();
    _childLimits.clear();
    _latestInvite = null;
    _myPermissions = const FamilyPermissions();
    _error = null;
    notifyListeners();
  }
}
