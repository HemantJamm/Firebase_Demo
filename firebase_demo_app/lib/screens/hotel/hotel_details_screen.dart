import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/hotel_catalog.dart';
import '../../providers/app_providers.dart';
import 'passenger_screen.dart';

class HotelDetailsScreen extends ConsumerStatefulWidget {
  const HotelDetailsScreen({super.key, required this.hotelId});

  final String hotelId;

  @override
  ConsumerState<HotelDetailsScreen> createState() => _HotelDetailsScreenState();
}

class _HotelDetailsScreenState extends ConsumerState<HotelDetailsScreen> {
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
    final hotel = HotelCatalog.byId(widget.hotelId);
    ref.read(bookingProvider.notifier).selectHotel(hotel);
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'view_item',
          eventLabel: 'Viewed ${hotel.name}',
          screenName: 'Hotel Details',
          itemId: hotel.id,
          itemName: hotel.name,
          category: 'hotel',
          value: hotel.pricePerNight,
        );
  }

  @override
  Widget build(BuildContext context) {
    final hotel = HotelCatalog.byId(widget.hotelId);
    final draft = ref.watch(bookingProvider);
    final wishlisted = draft.wishlist.any((item) => item.id == hotel.id);
    final nights = draft.query.nights;
    final total = hotel.pricePerNight * nights * draft.query.guests.rooms;

    return Scaffold(
      appBar: AppBar(
        title: Text(hotel.name),
        actions: [
          IconButton(
            icon: Icon(
              wishlisted ? Icons.favorite : Icons.favorite_border,
              color: wishlisted ? Colors.redAccent : null,
            ),
            onPressed: () {
              ref.read(bookingProvider.notifier).toggleWishlist(hotel);
              ref
                  .read(analyticsServiceProvider)
                  .log(
                    user: ref.read(sessionProvider),
                    eventName: wishlisted
                        ? 'remove_from_wishlist'
                        : 'add_to_wishlist',
                    eventLabel: wishlisted
                        ? 'Removed ${hotel.name}'
                        : 'Saved ${hotel.name}',
                    screenName: 'Hotel Details',
                    itemId: hotel.id,
                    itemName: hotel.name,
                    category: 'hotel',
                  );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: Color(hotel.imageColor),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(16),
            alignment: Alignment.bottomLeft,
            child: Text(
              hotel.location,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hotel.name,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${'★' * hotel.stars} · ${hotel.rating} rating · '
            '\$${hotel.pricePerNight.toStringAsFixed(0)} / night',
          ),
          const SizedBox(height: 12),
          Text(hotel.description),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amenity in hotel.amenities)
                Chip(label: Text(amenity)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              title: Text('$nights night(s) · ${draft.query.guests.rooms} room(s)'),
              subtitle: Text('Stay total \$${total.toStringAsFixed(0)}'),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ref
                  .read(analyticsServiceProvider)
                  .log(
                    user: ref.read(sessionProvider),
                    eventName: 'begin_checkout',
                    eventLabel: 'Continue to passengers',
                    screenName: 'Hotel Details',
                    itemId: hotel.id,
                    itemName: hotel.name,
                    category: 'hotel',
                    value: total,
                  );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PassengerScreen(),
                ),
              );
            },
            child: const Text('Select passengers'),
          ),
        ],
      ),
    );
  }
}
