import 'analytics_event.dart';

class JourneySession {
  JourneySession({
    required this.sessionId,
    required this.userId,
    required this.userName,
    required this.platform,
    required this.startedAt,
    this.endedAt,
    List<AnalyticsEvent>? events,
  }) : events = events ?? <AnalyticsEvent>[];

  final String sessionId;
  String userId;
  String userName;
  String platform;
  final DateTime startedAt;
  DateTime? endedAt;
  final List<AnalyticsEvent> events;

  Duration get duration {
    final end = endedAt ?? DateTime.now().toUtc();
    return end.difference(startedAt);
  }

  List<String> get journeySteps =>
      events.map((e) => e.screenName).toSet().toList(growable: false);

  Map<String, dynamic> toJson() {
    return {
      'session_id': sessionId,
      'user_id': userId,
      'user_name': userName,
      'platform': platform,
      'started_at': startedAt.toUtc().toIso8601String(),
      'ended_at': endedAt?.toUtc().toIso8601String(),
      'duration_ms': duration.inMilliseconds,
      'event_count': events.length,
      'journey_steps': journeySteps,
      'event_ids': events.map((e) => e.eventId).toList(),
      'is_demo_data': false,
      'schema_version': 2,
      'event_source': 'mobile_app',
    };
  }

  Map<String, dynamic> toCacheJson() {
    return {
      ...toJson(),
      'events': events.map((e) => e.toJson()).toList(),
    };
  }

  factory JourneySession.fromCacheJson(Map<String, dynamic> json) {
    final eventsRaw = json['events'];
    final events = <AnalyticsEvent>[];
    if (eventsRaw is List) {
      for (final item in eventsRaw) {
        if (item is Map<String, dynamic>) {
          events.add(AnalyticsEvent.fromJson(item));
        } else if (item is Map) {
          events.add(AnalyticsEvent.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return JourneySession(
      sessionId: json['session_id']?.toString() ?? 'unknown',
      userId: json['user_id']?.toString() ?? 'unknown',
      userName: json['user_name']?.toString() ?? 'Unknown',
      platform: json['platform']?.toString() ?? 'Unknown',
      startedAt: DateTime.parse(json['started_at'] as String),
      endedAt: json['ended_at'] == null
          ? null
          : DateTime.parse(json['ended_at'] as String),
      events: events,
    );
  }
}
