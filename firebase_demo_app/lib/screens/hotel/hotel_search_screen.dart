import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/app_providers.dart';
import 'hotel_listing_screen.dart';

class HotelSearchScreen extends ConsumerStatefulWidget {
  const HotelSearchScreen({super.key});

  @override
  ConsumerState<HotelSearchScreen> createState() => _HotelSearchScreenState();
}

class _HotelSearchScreenState extends ConsumerState<HotelSearchScreen> {
  late final TextEditingController _destination;
  var _logged = false;

  @override
  void initState() {
    super.initState();
    final query = ref.read(bookingProvider).query;
    _destination = TextEditingController(text: query.destination);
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
          eventLabel: 'Opened Hotel Search',
          screenName: 'Hotel Search',
          category: 'hotel',
        );
  }

  @override
  void dispose() {
    _destination.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool checkIn}) async {
    final query = ref.read(bookingProvider).query;
    final initial =
        (checkIn ? query.checkIn : query.checkOut) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    final next = checkIn
        ? query.copyWith(checkIn: picked)
        : query.copyWith(checkOut: picked);
    ref.read(bookingProvider.notifier).setQuery(next);
  }

  void _adjustGuests({
    int? adults,
    int? children,
    int? rooms,
  }) {
    final query = ref.read(bookingProvider).query;
    final guests = query.guests.copyWith(
      adults: adults,
      children: children,
      rooms: rooms,
    );
    ref.read(bookingProvider.notifier).setQuery(query.copyWith(guests: guests));
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(bookingProvider).query;
    final date = DateFormat('MMM d, yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Search hotels')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _destination,
            decoration: const InputDecoration(
              labelText: 'Destination',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(checkIn: true),
                  child: Text(
                    'Check-in\n${query.checkIn == null ? 'Select' : date.format(query.checkIn!)}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(checkIn: false),
                  child: Text(
                    'Check-out\n${query.checkOut == null ? 'Select' : date.format(query.checkOut!)}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Guests', style: TextStyle(fontWeight: FontWeight.w800)),
          _StepperRow(
            label: 'Adults',
            value: query.guests.adults,
            onMinus: query.guests.adults > 1
                ? () => _adjustGuests(adults: query.guests.adults - 1)
                : null,
            onPlus: () => _adjustGuests(adults: query.guests.adults + 1),
          ),
          _StepperRow(
            label: 'Children',
            value: query.guests.children,
            onMinus: query.guests.children > 0
                ? () => _adjustGuests(children: query.guests.children - 1)
                : null,
            onPlus: () => _adjustGuests(children: query.guests.children + 1),
          ),
          _StepperRow(
            label: 'Rooms',
            value: query.guests.rooms,
            onMinus: query.guests.rooms > 1
                ? () => _adjustGuests(rooms: query.guests.rooms - 1)
                : null,
            onPlus: () => _adjustGuests(rooms: query.guests.rooms + 1),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () {
              final next = query.copyWith(
                destination: _destination.text.trim().isEmpty
                    ? 'Dubai'
                    : _destination.text.trim(),
              );
              ref.read(bookingProvider.notifier).setQuery(next);
              ref
                  .read(analyticsServiceProvider)
                  .log(
                    user: ref.read(sessionProvider),
                    eventName: 'view_search_results',
                    eventLabel: 'Searched hotels in ${next.destination}',
                    screenName: 'Hotel Search',
                    category: 'hotel',
                    itemName: next.destination,
                  );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HotelListingScreen(),
                ),
              );
            },
            child: const Text('Show hotels'),
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final int value;
  final VoidCallback? onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(onPressed: onMinus, icon: const Icon(Icons.remove_circle_outline)),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
          IconButton(onPressed: onPlus, icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
    );
  }
}
