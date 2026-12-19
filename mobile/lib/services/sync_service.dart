import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';
import '../models/habit.dart';
import 'habit_storage_service.dart';

class SyncService {
  static const String _baseUrlKey = 'pm_sync_base_url';
  static const String _historyKey = 'pm_history';
  static const String defaultBaseUrl = AppConfig.serverUrl;
  static String _configuredBaseUrl = defaultBaseUrl;

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_baseUrlKey)?.trim();
    if (saved != null && saved.isNotEmpty) {
      _configuredBaseUrl = saved;
    }
  }

  static Future<void> setBaseUrl(String url) async {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    _configuredBaseUrl = trimmed.isEmpty ? defaultBaseUrl : trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, _configuredBaseUrl);
  }

  /// Auto-detect server origin on Web (works on LAN IP or localhost), configurable on native.
  static String get baseUrl => kIsWeb ? Uri.base.origin : _configuredBaseUrl;

  /// Check whether cloud sync is available (user signed in to Firebase)
  static Future<bool> isServerOnline() async {
    return _auth.currentUser != null;
  }

  /// Push local habits and daily history to Firestore, keeping SharedPreferences as offline cache
  static Future<bool> pushHabits(List<Habit> habits) async {
    await HabitStorageService.saveHabits(habits);
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;

    try {
      final userRef = _db.collection('users').doc(uid);
      final habitsRef = userRef.collection('habits');
      final historyRef = userRef.collection('history');

      final existingSnap = await habitsRef.get();
      final incomingIds = habits.map((h) => h.id.toString()).toSet();

      final batch = _db.batch();

      for (final doc in existingSnap.docs) {
        if (!incomingIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }

      for (final habit in habits) {
        final habitId = habit.id.toString();
        final data = habit.toMap()
          ..['updatedAt'] = FieldValue.serverTimestamp();
        batch.set(habitsRef.doc(habitId), data, SetOptions(merge: true));
      }

      // Sync cached history entries + today's snapshot to users/{uid}/history/{yyyy-MM-dd}
      final cachedHistory = await HabitStorageService.loadHistory();
      for (final entry in cachedHistory.entries) {
        batch.set(
          historyRef.doc(entry.key),
          {
            ...entry.value,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }

      final today = DateTime.now().toIso8601String().substring(0, 10);
      final doneCount = habits.where((h) => h.done).length;
      final total = habits.length;
      final pct = total == 0 ? 0 : ((doneCount / total) * 100).round();
      batch.set(
        historyRef.doc(today),
        {
          'pct': pct,
          'done': doneCount,
          'total': total,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pull latest habits and history from Firestore, falling back to SharedPreferences offline cache
  static Future<List<Habit>?> pullHabits() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      return HabitStorageService.loadHabits();
    }

    try {
      final userRef = _db.collection('users').doc(uid);
      final habitsSnap = await userRef.collection('habits').get();
      final historySnap = await userRef.collection('history').get();

      if (historySnap.docs.isNotEmpty) {
        final mergedHistory = await HabitStorageService.loadHistory();
        for (final doc in historySnap.docs) {
          final data = doc.data();
          mergedHistory[doc.id] = {
            'pct': (data['pct'] as num?)?.toInt() ?? 0,
            'done': (data['done'] as num?)?.toInt() ?? 0,
            'total': (data['total'] as num?)?.toInt() ?? 0,
          };
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_historyKey, json.encode(mergedHistory));
      }

      if (habitsSnap.docs.isNotEmpty) {
        final cloudHabits = habitsSnap.docs
            .map((doc) => Habit.fromMap(Map<String, dynamic>.from(doc.data())))
            .toList();
        await HabitStorageService.saveHabits(cloudHabits);
        return cloudHabits;
      }

      return await HabitStorageService.loadHabits();
    } catch (_) {
      return HabitStorageService.loadHabits();
    }
  }
}
