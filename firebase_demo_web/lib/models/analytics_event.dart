import 'package:cloud_firestore/cloud_firestore.dart';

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
    this.sessionId,
    this.itemId,
    this.itemName,
    this.category,
    this.value,
    this.isDemoData = false,
  });

  final String eventId;
  final String eventName;
  final String eventLabel;
  final String userId;
  final String userName;
  final String platform;
  final String screenName;
  final DateTime eventTime;
  final String? sessionId;
  final String? itemId;
  final String? itemName;
  final String? category;
  final double? value;
  final bool isDemoData;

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
      sessionId: json['session_id']?.toString(),
      eventTime: _parseTime(timeRaw),
      itemId: json['item_id']?.toString(),
      itemName: json['item_name']?.toString(),
      category: json['category']?.toString(),
      value: (json['value'] as num?)?.toDouble(),
      isDemoData: json['is_demo_data'] == true,
    );
  }

  static DateTime _parseTime(Object raw) {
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
    throw FormatException('Unsupported event_time: $raw');
  }

  String get sentence {
    final who = userName;
    switch (eventName) {
      case 'view_item':
        return '$who viewed ${itemName ?? 'an item'}.';
      case 'select_item':
        return '$who selected ${itemName ?? 'an item'}.';
      case 'add_to_wishlist':
        return '$who saved ${itemName ?? 'an item'} to wishlist.';
      case 'remove_from_wishlist':
        return '$who removed ${itemName ?? 'an item'} from wishlist.';
      case 'view_search_results':
        return '$who searched hotels in ${itemName ?? 'a destination'}.';
      case 'begin_checkout':
        return '$who continued the hotel booking flow.';
      case 'add_shipping_info':
        return '$who entered passenger details.';
      case 'add_payment_info':
        return '$who opened checkout.';
      case 'purchase':
        final amount = value == null
            ? ''
            : ' for \$${value!.toStringAsFixed(2)}';
        return '$who completed payment$amount.';
      case 'purchase_failed':
        return '$who hit a failed payment.';
      case 'booking_confirmed':
        return '$who saw booking confirmation.';
      case 'booking_failed':
        return '$who saw booking failed.';
      case 'app_session_start':
      case 'session_start':
        return '$who opened the app.';
      case 'app_session_end':
      case 'session_end':
        return '$who closed the app.';
      case 'select_category':
        return '$who opened ${category ?? 'a category'}.';
      case 'screen_view':
        return '$who opened $screenName.';
      default:
        return '$who · $eventLabel';
    }
  }
}
