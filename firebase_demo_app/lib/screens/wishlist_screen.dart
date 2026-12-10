import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../widgets/insight_scaffold.dart';
import 'hotel/hotel_details_screen.dart';

class WishlistScreen extends ConsumerStatefulWidget {
  const WishlistScreen({super.key});

  @override
  ConsumerState<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends ConsumerState<WishlistScreen> {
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
          eventLabel: 'Opened Wishlist',
          screenName: 'Wishlist',
        );
  }

  @override
  Widget build(BuildContext context) {
    final wishlist = ref.watch(bookingProvider).wishlist;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        const SectionHeader(
          'Wishlist',
          subtitle: 'Hotels you saved during this session.',
        ),
        const SizedBox(height: 16),
        if (wishlist.isEmpty)
          const EmptyState(
            title: 'No saved hotels',
            body: 'Open a hotel and tap the heart to save it here.',
          )
        else
          for (final hotel in wishlist)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Color(hotel.imageColor),
                  child: const Icon(Icons.hotel, color: Colors.white),
                ),
                title: Text(hotel.name),
                subtitle: Text(
                  '${hotel.location} · \$${hotel.pricePerNight.toStringAsFixed(0)}/night',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.favorite, color: Colors.redAccent),
                  onPressed: () {
                    ref.read(bookingProvider.notifier).toggleWishlist(hotel);
                    ref
                        .read(analyticsServiceProvider)
                        .log(
                          user: ref.read(sessionProvider),
                          eventName: 'remove_from_wishlist',
                          eventLabel: 'Removed ${hotel.name}',
                          screenName: 'Wishlist',
                          itemId: hotel.id,
                          itemName: hotel.name,
                          category: 'hotel',
                        );
                  },
                ),
                onTap: () {
                  ref.read(bookingProvider.notifier).selectHotel(hotel);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HotelDetailsScreen(hotelId: hotel.id),
                    ),
                  );
                },
              ),
            ),
      ],
    );
  }
}
