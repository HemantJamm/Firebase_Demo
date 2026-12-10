import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsSession {
  const AnalyticsSession({
    required this.sessionId,
    required this.userId,
    required this.userName,
    required this.platform,
    required this.startedAt,
    required this.endedAt,
    required this.eventCount,
    required this.journeySteps,
    required this.durationMs,
  });

  final String sessionId;
  final String userId;
  final String userName;
  final String platform;
  final DateTime startedAt;
  final DateTime endedAt;
  final int eventCount;
  final List<String> journeySteps;
  final int durationMs;

  Duration get duration => Duration(milliseconds: durationMs);

  factory AnalyticsSession.fromJson(Map<String, dynamic> json) {
    final id = json['session_id']?.toString();
    if (id == null) {
      throw const FormatException('Session missing id.');
    }
    final stepsRaw = json['journey_steps'];
    final steps = <String>[];
    if (stepsRaw is List) {
      for (final step in stepsRaw) {
        steps.add(step.toString());
      }
    }
    return AnalyticsSession(
      sessionId: id,
      userId: json['user_id']?.toString() ?? 'unknown',
      userName: json['user_name']?.toString() ?? 'Unknown',
      platform: json['platform']?.toString() ?? 'Unknown',
      startedAt: _parseTime(json['started_at']),
      endedAt: _parseTime(json['ended_at']),
      eventCount: (json['event_count'] as num?)?.toInt() ?? 0,
      journeySteps: steps,
      durationMs: (json['duration_ms'] as num?)?.toInt() ?? 0,
    );
  }

  static DateTime _parseTime(Object? raw) {
    if (raw == null) {
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
    if (raw is DateTime) {
      return raw;
    }
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is String) {
      return DateTime.parse(raw);
    }
    final dynamic value = raw;
    if (value.toDate is Function) {
      return value.toDate() as DateTime;
    }
    throw FormatException('Unsupported time: $raw');
  }
}
