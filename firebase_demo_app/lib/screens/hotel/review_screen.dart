import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/app_providers.dart';
import 'checkout_screen.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key});

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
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
    final draft = ref.read(bookingProvider);
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'screen_view',
          eventLabel: 'Opened Review',
          screenName: 'Review',
          category: 'hotel',
          itemId: draft.hotel?.id,
          itemName: draft.hotel?.name,
          value: draft.totalAmount,
        );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingProvider);
    final hotel = draft.hotel;
    final passenger = draft.passenger;
    final date = DateFormat('MMM d, yyyy');

    if (hotel == null || passenger == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review')),
        body: const Center(child: Text('Missing booking details.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Review booking')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              title: Text(hotel.name),
              subtitle: Text(hotel.location),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Stay dates'),
              subtitle: Text(
                '${date.format(draft.query.checkIn!)} → '
                '${date.format(draft.query.checkOut!)} · '
                '${draft.query.nights} night(s)',
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Guests'),
              subtitle: Text(
                '${draft.query.guests.adults} adults · '
                '${draft.query.guests.children} children · '
                '${draft.query.guests.rooms} room(s)',
              ),
            ),
          ),
          Card(
            child: ListTile(
              title: Text(passenger.fullName),
              subtitle: Text('${passenger.email}\n${passenger.phone}'),
              isThreeLine: true,
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Total'),
              trailing: Text(
                '\$${draft.totalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ref
                  .read(analyticsServiceProvider)
                  .log(
                    user: ref.read(sessionProvider),
                    eventName: 'add_payment_info',
                    eventLabel: 'Proceeded to checkout',
                    screenName: 'Review',
                    itemId: hotel.id,
                    itemName: hotel.name,
                    category: 'hotel',
                    value: draft.totalAmount,
                  );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CheckoutScreen(),
                ),
              );
            },
            child: const Text('Go to checkout'),
          ),
        ],
      ),
    );
  }
}
