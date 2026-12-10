import 'package:flutter_test/flutter_test.dart';
import 'package:insight_admin/models/analytics_event.dart';
import 'package:insight_admin/models/analytics_session.dart';
import 'package:insight_admin/services/activity_repository.dart';

void main() {
  test('groups events under user sessions', () {
    final started = DateTime.utc(2026, 1, 1, 10);
    final ended = DateTime.utc(2026, 1, 1, 10, 5);
    final feed = ActivityFeed(
      sessions: [
        AnalyticsSession(
          sessionId: 'sess_1',
          userId: 'u1',
          userName: 'Sara',
          platform: 'iOS',
          startedAt: started,
          endedAt: ended,
          eventCount: 2,
          journeySteps: const ['Home', 'Hotel Listing'],
          durationMs: ended.difference(started).inMilliseconds,
        ),
      ],
      events: [
        AnalyticsEvent(
          eventId: 'e1',
          eventName: 'screen_view',
          eventLabel: 'Opened Home',
          userId: 'u1',
          userName: 'Sara',
          platform: 'iOS',
          screenName: 'Home',
          eventTime: started,
          sessionId: 'sess_1',
        ),
        AnalyticsEvent(
          eventId: 'e2',
          eventName: 'view_item',
          eventLabel: 'Viewed hotel',
          userId: 'u1',
          userName: 'Sara',
          platform: 'iOS',
          screenName: 'Hotel Details',
          eventTime: ended,
          sessionId: 'sess_1',
          itemName: 'Marina Bay Grand',
        ),
      ],
    );

    final groups = ActivityRepository.groupByUserThenSession(feed);
    expect(groups, hasLength(1));
    expect(groups.first.sessions, hasLength(1));
    expect(groups.first.sessions.first.events, hasLength(2));
  });
}
