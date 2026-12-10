import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

import '../models/analytics_event.dart';
import '../models/demo_user.dart';
import '../models/journey_session.dart';
import 'local_event_cache.dart';

class LoggingResult {
  const LoggingResult({
    required this.eventId,
    required this.cached,
    this.issue,
  });

  final String eventId;
  final bool cached;
  final String? issue;
}

/// Buffers the user journey locally for the open app session.
///
/// - Live sync OFF (default): upload on background/close / manual upload.
/// - Live sync ON: each event is also pushed to Firestore so admin updates live.
class AnalyticsService {
  AnalyticsService({
    required this.firestoreReady,
    required this.analyticsReady,
    LocalEventCache? cache,
  }) : _cache = cache ?? LocalEventCache();

  final bool firestoreReady;
  final bool analyticsReady;
  final LocalEventCache _cache;

  JourneySession? _session;
  final _updates = StreamController<void>.broadcast();
  final _liveSyncUpdates = StreamController<bool>.broadcast();
  var _flushing = false;
  var _liveAdminSync = false;
  var _prefsLoaded = false;

  JourneySession? get activeSession => _session;

  bool get liveAdminSync => _liveAdminSync;

  Stream<bool> watchLiveAdminSync() => _liveSyncUpdates.stream;

  List<AnalyticsEvent> get localEvents =>
      List.unmodifiable((_session?.events ?? const []).reversed.toList());

  Stream<List<AnalyticsEvent>> watchLocal() {
    return Stream.multi((listener) {
      listener.add(localEvents);
      final sub = _updates.stream.listen((_) => listener.add(localEvents));
      listener.onCancel = sub.cancel;
    });
  }

  Future<void> ensurePrefsLoaded() async {
    if (_prefsLoaded) {
      return;
    }
    _liveAdminSync = await _cache.readLiveAdminSync();
    _prefsLoaded = true;
    _liveSyncUpdates.add(_liveAdminSync);
  }

  Future<void> setLiveAdminSync(bool enabled) async {
    await ensurePrefsLoaded();
    if (_liveAdminSync == enabled) {
      return;
    }
    _liveAdminSync = enabled;
    await _cache.writeLiveAdminSync(enabled);
    _liveSyncUpdates.add(enabled);

    if (enabled) {
      // Push whatever is already buffered so admin catches up immediately.
      await flushToServer(finalize: false);
    }
  }

  Future<void> startSession(DemoUser user) async {
    await ensurePrefsLoaded();
    await _flushPendingFromDisk();

    final recovered = await _cache.readActive();
    if (recovered != null && recovered.events.isNotEmpty) {
      recovered.endedAt ??= DateTime.now().toUtc();
      await _cache.enqueuePending(recovered);
      await _cache.clearActive();
      await _flushPendingFromDisk();
    } else {
      await _cache.clearActive();
    }

    _session = JourneySession(
      sessionId: 'sess_${DateTime.now().microsecondsSinceEpoch}',
      userId: user.id,
      userName: user.name,
      platform: user.platform,
      startedAt: DateTime.now().toUtc(),
    );
    await _persistActive();
    _updates.add(null);

    await log(
      user: user,
      eventName: 'app_session_start',
      eventLabel: 'App session started',
      screenName: 'App',
    );
  }

  void updateUser(DemoUser user) {
    final session = _session;
    if (session == null) {
      return;
    }
    session.userId = user.id;
    session.userName = user.name;
    session.platform = user.platform;
    unawaited(_persistActive());
  }

  Future<LoggingResult> log({
    required DemoUser user,
    required String eventName,
    required String eventLabel,
    required String screenName,
    String? itemId,
    String? itemName,
    String? category,
    double? value,
  }) async {
    await ensurePrefsLoaded();

    var session = _session;
    if (session == null) {
      await startSession(user);
      session = _session!;
    }

    session.userId = user.id;
    session.userName = user.name;
    session.platform = user.platform;

    final event = AnalyticsEvent(
      eventId: 'evt_${DateTime.now().microsecondsSinceEpoch}',
      eventName: eventName,
      eventLabel: eventLabel,
      userId: user.id,
      userName: user.name,
      platform: user.platform,
      screenName: screenName,
      sessionId: session.sessionId,
      eventTime: DateTime.now().toUtc(),
      itemId: itemId,
      itemName: itemName,
      category: category,
      value: value,
      isDemoData: false,
    );

    session.events.add(event);
    await _persistActive();
    _updates.add(null);

    if (analyticsReady) {
      try {
        final analytics = FirebaseAnalytics.instance;
        await analytics.setUserId(id: user.id);
        await analytics.setUserProperty(name: 'user_tier', value: user.tier);
        await analytics.setUserProperty(name: 'platform', value: user.platform);
        await analytics.logEvent(
          name: eventName,
          parameters: {
            'screen_name': screenName,
            'session_id': session.sessionId,
            'item_id': ?itemId,
            'item_name': ?itemName,
            'category': ?category,
            'value': ?value,
          },
        );
      } catch (error, stack) {
        debugPrint('Analytics write failed: $error\n$stack');
      }
    }

    if (_liveAdminSync) {
      // Keep session open; push latest snapshot to admin in realtime.
      unawaited(flushToServer(finalize: false));
    }

    return LoggingResult(eventId: event.eventId, cached: true);
  }

  /// Upload the current journey. [finalize] ends the session (app close).
  Future<void> flushToServer({required bool finalize}) async {
    final session = _session;
    if (session == null) {
      await _flushPendingFromDisk();
      return;
    }

    final endedAt = DateTime.now().toUtc();
    final snapshot = JourneySession(
      sessionId: session.sessionId,
      userId: session.userId,
      userName: session.userName,
      platform: session.platform,
      startedAt: session.startedAt,
      endedAt: endedAt,
      events: [...session.events],
    );

    if (finalize &&
        (snapshot.events.isEmpty ||
            snapshot.events.last.eventName != 'app_session_end')) {
      snapshot.events.add(
        AnalyticsEvent(
          eventId: 'evt_${DateTime.now().microsecondsSinceEpoch}',
          eventName: 'app_session_end',
          eventLabel: 'App session ended',
          userId: snapshot.userId,
          userName: snapshot.userName,
          platform: snapshot.platform,
          screenName: 'App',
          sessionId: snapshot.sessionId,
          eventTime: endedAt,
        ),
      );
    }

    await _cache.enqueuePending(snapshot);

    if (finalize) {
      await _cache.clearActive();
      _session = null;
      _updates.add(null);
    } else {
      await _persistActive();
    }

    await _flushPendingFromDisk();
  }

  Future<bool> _flushPendingFromDisk() async {
    if (!firestoreReady) {
      return false;
    }
    if (_flushing) {
      return false;
    }
    _flushing = true;
    try {
      final pending = await _cache.readPending();
      if (pending.isEmpty) {
        return true;
      }

      final remaining = <JourneySession>[];
      for (final session in pending) {
        try {
          await _uploadSession(session);
        } catch (error, stack) {
          debugPrint('Session upload failed: $error\n$stack');
          remaining.add(session);
        }
      }
      await _cache.writePending(remaining);
      return remaining.isEmpty;
    } finally {
      _flushing = false;
    }
  }

  Future<void> _uploadSession(JourneySession session) async {
    final firestore = FirebaseFirestore.instance;

    const chunkSize = 400;
    for (var i = 0; i < session.events.length; i += chunkSize) {
      final chunk = session.events.skip(i).take(chunkSize);
      final batch = firestore.batch();
      for (final event in chunk) {
        batch.set(
          firestore.collection('analytics_logs').doc(event.eventId),
          _eventPayload(event),
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    }

    final sessionBatch = firestore.batch();
    sessionBatch.set(
      firestore.collection('analytics_sessions').doc(session.sessionId),
      _sessionPayload(session),
      SetOptions(merge: true),
    );
    await sessionBatch.commit();
  }

  Map<String, dynamic> _eventPayload(AnalyticsEvent event) {
    final payload = event.toJson(useServerTimestamp: true);
    payload['event_time'] = Timestamp.fromDate(event.eventTime.toUtc());
    payload['created_at'] = FieldValue.serverTimestamp();
    payload['ingested_at'] = FieldValue.serverTimestamp();
    payload['is_demo_data'] = false;
    payload['schema_version'] = event.schemaVersion;
    payload['session_id'] = event.sessionId;
    payload.removeWhere((_, value) => value == null);
    return payload;
  }

  Map<String, dynamic> _sessionPayload(JourneySession session) {
    final endedAt = session.endedAt ?? DateTime.now().toUtc();
    return <String, dynamic>{
      'session_id': session.sessionId,
      'user_id': session.userId,
      'user_name': session.userName,
      'platform': session.platform,
      'started_at': Timestamp.fromDate(session.startedAt.toUtc()),
      'ended_at': Timestamp.fromDate(endedAt.toUtc()),
      'duration_ms': endedAt.difference(session.startedAt).inMilliseconds,
      'event_count': session.events.length,
      'journey_steps': session.journeySteps,
      'event_ids': session.events.map((e) => e.eventId).toList(),
      'is_demo_data': false,
      'schema_version': 2,
      'event_source': 'mobile_app',
      'uploaded_at': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _persistActive() async {
    final session = _session;
    if (session == null) {
      return;
    }
    await _cache.saveActive(session);
  }

  void dispose() {
    _updates.close();
    _liveSyncUpdates.close();
  }
}
