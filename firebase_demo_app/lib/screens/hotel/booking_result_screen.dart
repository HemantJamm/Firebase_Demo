import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/app_providers.dart';

class BookingResultScreen extends ConsumerStatefulWidget {
  const BookingResultScreen({super.key, required this.success});

  final bool success;

  @override
  ConsumerState<BookingResultScreen> createState() =>
      _BookingResultScreenState();
}

class _BookingResultScreenState extends ConsumerState<BookingResultScreen> {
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
    final booking = ref.read(bookingProvider).lastBooking;
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: widget.success ? 'booking_confirmed' : 'booking_failed',
          eventLabel: widget.success
              ? 'Opened booking confirmation'
              : 'Opened booking failed screen',
          screenName: 'Booking Result',
          itemId: booking?.hotel.id,
          itemName: booking?.hotel.name,
          category: 'hotel',
          value: booking?.totalAmount,
        );
  }

  void _backToHome() {
    ref.read(bookingProvider.notifier).resetFlow();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final booking = ref.watch(bookingProvider).lastBooking;
    final success = widget.success;

    return Scaffold(
      appBar: AppBar(
        title: Text(success ? 'Booking confirmed' : 'Payment failed'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              success ? Icons.check_circle : Icons.error_outline,
              size: 72,
              color: success ? const Color(0xFF0F6E56) : Colors.redAccent,
            ),
            const SizedBox(height: 16),
            Text(
              success
                  ? 'Your hotel stay is booked.'
                  : 'Payment did not go through.',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (booking != null)
              Text(
                success
                    ? '${booking.hotel.name}\nBooking ${booking.bookingId}\n'
                        '\$${booking.totalAmount.toStringAsFixed(0)} charged (demo)'
                    : 'No charge was made. You can retry checkout from the hotel details.',
                textAlign: TextAlign.center,
              ),
            const Spacer(),
            FilledButton(
              onPressed: _backToHome,
              child: const Text('Back to home'),
            ),
            if (!success) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Try payment again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
