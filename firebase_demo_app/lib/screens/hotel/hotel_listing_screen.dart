import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/hotel_catalog.dart';
import '../../providers/app_providers.dart';
import 'hotel_details_screen.dart';

class HotelListingScreen extends ConsumerStatefulWidget {
  const HotelListingScreen({super.key});

  @override
  ConsumerState<HotelListingScreen> createState() => _HotelListingScreenState();
}

class _HotelListingScreenState extends ConsumerState<HotelListingScreen> {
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
    final destination = ref.read(bookingProvider).query.destination;
    await ref
        .read(analyticsServiceProvider)
        .log(
          user: ref.read(sessionProvider),
          eventName: 'screen_view',
          eventLabel: 'Opened Hotel Listing',
          screenName: 'Hotel Listing',
          category: 'hotel',
          itemName: destination,
        );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(bookingProvider).query;
    final hotels = HotelCatalog.search(query.destination);

    return Scaffold(
      appBar: AppBar(
        title: Text('${query.destination} hotels'),
      ),
      body: hotels.isEmpty
          ? const Center(child: Text('No hotels match this search.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: hotels.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final hotel = hotels[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      ref.read(bookingProvider.notifier).selectHotel(hotel);
                      ref
                          .read(analyticsServiceProvider)
                          .log(
                            user: ref.read(sessionProvider),
                            eventName: 'select_item',
                            eventLabel: 'Selected ${hotel.name}',
                            screenName: 'Hotel Listing',
                            itemId: hotel.id,
                            itemName: hotel.name,
                            category: 'hotel',
                            value: hotel.pricePerNight,
                          );
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              HotelDetailsScreen(hotelId: hotel.id),
                        ),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 120,
                          width: double.infinity,
                          color: Color(hotel.imageColor),
                          padding: const EdgeInsets.all(14),
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            hotel.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(hotel.location),
                              const SizedBox(height: 4),
                              Text(
                                '${'★' * hotel.stars} · ${hotel.rating} · '
                                '\$${hotel.pricePerNight.toStringAsFixed(0)} / night',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hotel.amenities.join(' · '),
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
