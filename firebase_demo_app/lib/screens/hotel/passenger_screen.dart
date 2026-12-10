import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/hotel.dart';
import '../../providers/app_providers.dart';
import 'review_screen.dart';

class PassengerScreen extends ConsumerStatefulWidget {
  const PassengerScreen({super.key});

  @override
  ConsumerState<PassengerScreen> createState() => _PassengerScreenState();
}

class _PassengerScreenState extends ConsumerState<PassengerScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  var _logged = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(bookingProvider).passenger;
    final user = ref.read(sessionProvider);
    final parts = user.name.split(' ');
    _first = TextEditingController(
      text: existing?.firstName ?? parts.first,
    );
    _last = TextEditingController(
      text: existing?.lastName ?? (parts.length > 1 ? parts.sublist(1).join(' ') : 'Traveler'),
    );
    _email = TextEditingController(
      text: existing?.email ??
          '${user.name.toLowerCase().replaceAll(' ', '.')}@example.com',
    );
    _phone = TextEditingController(text: existing?.phone ?? '+971500000000');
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
          eventLabel: 'Opened Passenger Selection',
          screenName: 'Passenger Selection',
          category: 'hotel',
        );
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final guests = ref.watch(bookingProvider).query.guests;

    return Scaffold(
      appBar: AppBar(title: const Text('Passengers')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Lead guest for ${guests.totalGuests} traveler(s)',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _first,
              decoration: const InputDecoration(
                labelText: 'First name',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _last,
              decoration: const InputDecoration(
                labelText: 'Last name',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || !value.contains('@') ? 'Valid email required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().length < 8 ? 'Required' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (!(_formKey.currentState?.validate() ?? false)) {
                  return;
                }
                final passenger = PassengerInfo(
                  firstName: _first.text.trim(),
                  lastName: _last.text.trim(),
                  email: _email.text.trim(),
                  phone: _phone.text.trim(),
                );
                ref.read(bookingProvider.notifier).setPassenger(passenger);
                ref
                    .read(analyticsServiceProvider)
                    .log(
                      user: ref.read(sessionProvider),
                      eventName: 'add_shipping_info',
                      eventLabel: 'Passenger details saved',
                      screenName: 'Passenger Selection',
                      category: 'hotel',
                      itemName: passenger.fullName,
                    );
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ReviewScreen(),
                  ),
                );
              },
              child: const Text('Continue to review'),
            ),
          ],
        ),
      ),
    );
  }
}
