import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';
import 'booking_result_screen.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  var _logged = false;
  var _paying = false;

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
          eventLabel: 'Opened Checkout',
          screenName: 'Checkout',
          category: 'hotel',
          itemId: draft.hotel?.id,
          itemName: draft.hotel?.name,
          value: draft.totalAmount,
        );
  }

  Future<void> _pay({required bool success}) async {
    final draft = ref.read(bookingProvider);
    final passenger = draft.passenger;
    final hotel = draft.hotel;
    if (passenger == null || hotel == null || _paying) {
      return;
    }

    setState(() => _paying = true);
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: success ? 'purchase' : 'purchase_failed',
          eventLabel: success
              ? 'Debug payment success'
              : 'Debug payment failed',
          screenName: 'Checkout',
          itemId: hotel.id,
          itemName: hotel.name,
          category: 'hotel',
          value: draft.totalAmount,
        );

    ref
        .read(bookingProvider.notifier)
        .completeBooking(
          paymentStatus: success ? 'success' : 'failed',
          passenger: passenger,
        );

    if (!mounted) {
      return;
    }
    setState(() => _paying = false);
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => BookingResultScreen(success: success),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              title: Text(draft.hotel?.name ?? 'Hotel'),
              subtitle: Text(
                'Pay \$${draft.totalAmount.toStringAsFixed(0)} (demo)',
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8C47A)),
            ),
            child: const Text(
              'Debug payments only. Choose success or failed to simulate the result.',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _paying ? null : () => _pay(success: true),
            child: Text(_paying ? 'Processing…' : 'Pay — Success'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: _paying ? null : () => _pay(success: false),
            child: const Text('Pay — Failed'),
          ),
        ],
      ),
    );
  }
}
