import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/journey_session.dart';

class LocalEventCache {
  static const _pendingKey = 'pending_journey_sessions_v1';
  static const _activeKey = 'active_journey_session_v1';
  static const _liveSyncKey = 'live_admin_sync_v1';

  Future<bool> readLiveAdminSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_liveSyncKey) ?? false;
  }

  Future<void> writeLiveAdminSync(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_liveSyncKey, enabled);
  }

  Future<void> saveActive(JourneySession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeKey, jsonEncode(session.toCacheJson()));
  }

  Future<JourneySession?> readActive() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      return JourneySession.fromCacheJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clearActive() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeKey);
  }

  Future<void> enqueuePending(JourneySession session) async {
    final prefs = await SharedPreferences.getInstance();
    final pending = await readPending();
    final withoutDup = pending
        .where((item) => item.sessionId != session.sessionId)
        .toList();
    withoutDup.add(session);
    await prefs.setString(
      _pendingKey,
      jsonEncode(withoutDup.map((s) => s.toCacheJson()).toList()),
    );
  }

  Future<List<JourneySession>> readPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (item) => JourneySession.fromCacheJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> writePending(List<JourneySession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    if (sessions.isEmpty) {
      await prefs.remove(_pendingKey);
      return;
    }
    await prefs.setString(
      _pendingKey,
      jsonEncode(sessions.map((s) => s.toCacheJson()).toList()),
    );
  }
}
