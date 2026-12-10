import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/analytics_event.dart';
import '../models/analytics_session.dart';

class SessionActivity {
  const SessionActivity({
    required this.session,
    required this.events,
  });

  final AnalyticsSession session;
  final List<AnalyticsEvent> events;
}

class UserActivityGroup {
  const UserActivityGroup({
    required this.userId,
    required this.userName,
    required this.platform,
    required this.sessions,
  });

  final String userId;
  final String userName;
  final String platform;
  final List<SessionActivity> sessions;

  int get eventCount =>
      sessions.fold(0, (total, session) => total + session.events.length);

  int get sessionCount => sessions.length;
}

class ActivityFeed {
  const ActivityFeed({
    required this.events,
    required this.sessions,
  });

  final List<AnalyticsEvent> events;
  final List<AnalyticsSession> sessions;
}

class ActivityRepository {
  ActivityRepository({required this.firestoreReady});

  final bool firestoreReady;

  Stream<ActivityFeed> watchFeed({int limit = 300}) {
    if (!firestoreReady) {
      return Stream.value(
        const ActivityFeed(events: [], sessions: []),
      );
    }

    // Combine two Firestore snapshot streams with independent subscriptions.
    // The previous asyncExpand + shared sessionsStream broke after the first
    // events update (single-subscription reuse), so admin stayed empty/error
    // even when analytics_logs already had documents.
    final controller = StreamController<ActivityFeed>();
    QuerySnapshot<Map<String, dynamic>>? latestEvents;
    QuerySnapshot<Map<String, dynamic>>? latestSessions;

    void emitIfReady() {
      final eventSnap = latestEvents;
      final sessionSnap = latestSessions;
      if (eventSnap == null || sessionSnap == null || controller.isClosed) {
        return;
      }

      final events = <AnalyticsEvent>[];
      for (final doc in eventSnap.docs) {
        try {
          final event = AnalyticsEvent.fromJson(doc.data());
          if (event.isDemoData) {
            continue;
          }
          events.add(event);
        } catch (error, stack) {
          debugPrint(
            'Skipping analytics_logs/${doc.id}: $error\n$stack',
          );
        }
      }

      final sessions = <AnalyticsSession>[];
      for (final doc in sessionSnap.docs) {
        try {
          final data = doc.data();
          if (data['is_demo_data'] == true) {
            continue;
          }
          sessions.add(AnalyticsSession.fromJson(data));
        } catch (error, stack) {
          debugPrint(
            'Skipping analytics_sessions/${doc.id}: $error\n$stack',
          );
        }
      }

      events.sort((a, b) => b.eventTime.compareTo(a.eventTime));
      sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));

      debugPrint(
        'Admin feed: ${events.length}/${eventSnap.docs.length} events, '
        '${sessions.length}/${sessionSnap.docs.length} sessions '
        '(project=${FirebaseFirestore.instance.app.options.projectId})',
      );
      controller.add(ActivityFeed(events: events, sessions: sessions));
    }

    // No orderBy: docs missing event_time/started_at are excluded from
    // ordered queries in Firestore, which made admin look empty while the
    // Console still showed documents. Sort client-side instead.
    final eventsSub = FirebaseFirestore.instance
        .collection('analytics_logs')
        .limit(limit)
        .snapshots()
        .listen(
          (snap) {
            latestEvents = snap;
            emitIfReady();
          },
          onError: (Object error, StackTrace stack) {
            debugPrint('analytics_logs listen failed: $error\n$stack');
            controller.addError(error, stack);
          },
        );

    final sessionsSub = FirebaseFirestore.instance
        .collection('analytics_sessions')
        .limit(100)
        .snapshots()
        .listen(
          (snap) {
            latestSessions = snap;
            emitIfReady();
          },
          onError: (Object error, StackTrace stack) {
            debugPrint('analytics_sessions listen failed: $error\n$stack');
            controller.addError(error, stack);
          },
        );

    controller.onCancel = () async {
      await eventsSub.cancel();
      await sessionsSub.cancel();
    };

    return controller.stream;
  }

  /// Deletes every document in analytics_logs and analytics_sessions.
  Future<int> deleteAllActivity() async {
    if (!firestoreReady) {
      throw StateError('Firestore is not connected.');
    }

    final firestore = FirebaseFirestore.instance;
    var deleted = 0;
    deleted += await _deleteCollection(firestore.collection('analytics_logs'));
    deleted += await _deleteCollection(
      firestore.collection('analytics_sessions'),
    );
    return deleted;
  }

  Future<int> _deleteCollection(CollectionReference<Map<String, dynamic>> ref) async {
    var deleted = 0;
    while (true) {
      final snapshot = await ref.limit(400).get();
      if (snapshot.docs.isEmpty) {
        break;
      }
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      deleted += snapshot.docs.length;
    }
    return deleted;
  }

  static List<UserActivityGroup> groupByUserThenSession(ActivityFeed feed) {
    final eventsBySession = <String, List<AnalyticsEvent>>{};
    for (final event in feed.events) {
      final sessionId = event.sessionId ?? 'unknown_session';
      eventsBySession.putIfAbsent(sessionId, () => []).add(event);
    }

    final sessionsByUser = <String, List<SessionActivity>>{};
    final userMeta = <String, ({String name, String platform})>{};

    for (final session in feed.sessions) {
      final events = [
        ...(eventsBySession[session.sessionId] ?? const <AnalyticsEvent>[]),
      ]..sort((a, b) => a.eventTime.compareTo(b.eventTime));
      sessionsByUser.putIfAbsent(session.userId, () => []).add(
        SessionActivity(session: session, events: events),
      );
      userMeta[session.userId] = (
        name: session.userName,
        platform: session.platform,
      );
    }

    // Include events whose session doc is not present yet.
    for (final entry in eventsBySession.entries) {
      final already = feed.sessions.any((s) => s.sessionId == entry.key);
      if (already || entry.value.isEmpty) {
        continue;
      }
      final sorted = [...entry.value]
        ..sort((a, b) => a.eventTime.compareTo(b.eventTime));
      final first = sorted.first;
      final last = sorted.last;
      final synthetic = AnalyticsSession(
        sessionId: entry.key,
        userId: first.userId,
        userName: first.userName,
        platform: first.platform,
        startedAt: first.eventTime,
        endedAt: last.eventTime,
        eventCount: sorted.length,
        journeySteps: sorted.map((e) => e.screenName).toSet().toList(),
        durationMs: last.eventTime.difference(first.eventTime).inMilliseconds,
      );
      sessionsByUser.putIfAbsent(first.userId, () => []).add(
        SessionActivity(session: synthetic, events: sorted),
      );
      userMeta[first.userId] = (
        name: first.userName,
        platform: first.platform,
      );
    }

    final groups = sessionsByUser.entries.map((entry) {
      final sessions = [...entry.value]
        ..sort(
          (a, b) => b.session.startedAt.compareTo(a.session.startedAt),
        );
      final meta = userMeta[entry.key]!;
      return UserActivityGroup(
        userId: entry.key,
        userName: meta.name,
        platform: meta.platform,
        sessions: sessions,
      );
    }).toList()
      ..sort((a, b) => b.eventCount.compareTo(a.eventCount));

    return groups;
  }
}
