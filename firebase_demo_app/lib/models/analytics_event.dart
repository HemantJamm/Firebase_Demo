class AnalyticsEvent {
  const AnalyticsEvent({
    required this.eventId,
    required this.eventName,
    required this.eventLabel,
    required this.userId,
    required this.userName,
    required this.platform,
    required this.screenName,
    required this.eventTime,
    required this.sessionId,
    this.itemId,
    this.itemName,
    this.category,
    this.value,
    this.isDemoData = false,
    this.schemaVersion = 2,
  });

  final String eventId;
  final String eventName;
  final String eventLabel;
  final String userId;
  final String userName;
  final String platform;
  final String screenName;
  final DateTime eventTime;
  final String sessionId;
  final String? itemId;
  final String? itemName;
  final String? category;
  final double? value;
  final bool isDemoData;
  final int schemaVersion;

  Map<String, dynamic> toJson({bool useServerTimestamp = false}) {
    return {
      'event_id': eventId,
      'event_name': eventName,
      'event_label': eventLabel,
      'user_id': userId,
      'user_name': userName,
      'platform': platform,
      'screen_name': screenName,
      'session_id': sessionId,
      'event_time': eventTime.toUtc().toIso8601String(),
      if (!useServerTimestamp)
        'created_at': eventTime.toUtc().toIso8601String(),
      'item_id': itemId,
      'item_name': itemName,
      'category': category,
      'value': value,
      'currency': value == null ? null : 'USD',
      'event_source': 'mobile_app',
      'is_demo_data': isDemoData,
      'schema_version': schemaVersion,
    }..removeWhere((_, value) => value == null);
  }

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) {
    final id = json['event_id']?.toString();
    final name = json['event_name']?.toString();
    final timeRaw = json['event_time'];
    if (id == null || name == null || timeRaw == null) {
      throw const FormatException('Event is missing id, name, or time.');
    }
    return AnalyticsEvent(
      eventId: id,
      eventName: name,
      eventLabel: json['event_label']?.toString() ?? name,
      userId: json['user_id']?.toString() ?? 'unknown',
      userName: json['user_name']?.toString() ?? 'Unknown',
      platform: json['platform']?.toString() ?? 'Unknown',
      screenName: json['screen_name']?.toString() ?? 'Unknown',
      sessionId: json['session_id']?.toString() ?? 'unknown_session',
      eventTime: _parseTime(timeRaw),
      itemId: json['item_id']?.toString(),
      itemName: json['item_name']?.toString(),
      category: json['category']?.toString(),
      value: (json['value'] as num?)?.toDouble(),
      isDemoData: json['is_demo_data'] == true,
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 2,
    );
  }

  static DateTime _parseTime(Object raw) {
    if (raw is DateTime) {
      return raw;
    }
    if (raw is String) {
      return DateTime.parse(raw);
    }
    final dynamic value = raw;
    if (value.toDate is Function) {
      return value.toDate() as DateTime;
    }
    throw FormatException('Unsupported event_time: $raw');
  }
}
