import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/app_providers.dart';
import '../widgets/insight_scaffold.dart';

class MyTripsScreen extends ConsumerStatefulWidget {
  const MyTripsScreen({super.key});

  @override
  ConsumerState<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends ConsumerState<MyTripsScreen> {
  var _logged = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _logOpen());
  }

  Future<void> _logOpen() async {
    if (_logged) {
      return;
    }
    _logged = true;
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'screen_view',
          eventLabel: 'Opened My Trips',
          screenName: 'My Trips',
        );
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(bookingProvider).trips;
    final date = DateFormat('MMM d, yyyy');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const SectionHeader(
          'My Trips',
          subtitle: 'Successful hotel bookings from this device session.',
        ),
        const SizedBox(height: 16),
        if (trips.isEmpty)
          const EmptyState(
            title: 'No trips yet',
            body: 'Complete a hotel checkout with success payment to see trips here.',
          )
        else
          for (final trip in trips)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(trip.hotel.imageColor),
                  child: const Icon(Icons.flight_takeoff, color: Colors.white),
                ),
                title: Text(trip.hotel.name),
                subtitle: Text(
                  '${trip.hotel.location}\n'
                  '${date.format(trip.query.checkIn ?? trip.createdAt)}'
                  ' → ${date.format(trip.query.checkOut ?? trip.createdAt)}\n'
                  'Booking ${trip.bookingId} · \$${trip.totalAmount.toStringAsFixed(0)}',
                ),
                isThreeLine: true,
              ),
            ),
      ],
    );
  }
}
