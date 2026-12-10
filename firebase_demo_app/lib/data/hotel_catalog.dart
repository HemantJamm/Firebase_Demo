import '../models/hotel.dart';

class HotelCatalog {
  static final hotels = <Hotel>[
    Hotel(
      id: 'hotel_001',
      name: 'Marina Bay Grand',
      city: 'Dubai',
      country: 'UAE',
      pricePerNight: 189,
      rating: 4.7,
      stars: 5,
      amenities: const ['Pool', 'Spa', 'Wifi', 'Breakfast'],
      description:
          'Waterfront luxury stay with marina views and rooftop dining.',
      imageColor: 0xFF0F6E56,
    ),
    Hotel(
      id: 'hotel_002',
      name: 'Desert Palm Resort',
      city: 'Dubai',
      country: 'UAE',
      pricePerNight: 142,
      rating: 4.5,
      stars: 4,
      amenities: const ['Pool', 'Gym', 'Wifi', 'Parking'],
      description: 'Quiet resort near the desert with spacious family rooms.',
      imageColor: 0xFF9A6700,
    ),
    Hotel(
      id: 'hotel_003',
      name: 'City Lights Boutique',
      city: 'Dubai',
      country: 'UAE',
      pricePerNight: 98,
      rating: 4.3,
      stars: 4,
      amenities: const ['Wifi', 'Cafe', 'Airport shuttle'],
      description: 'Compact boutique hotel close to shopping and nightlife.',
      imageColor: 0xFF1D4E89,
    ),
    Hotel(
      id: 'hotel_004',
      name: 'Old Town Heritage Inn',
      city: 'Dubai',
      country: 'UAE',
      pricePerNight: 76,
      rating: 4.2,
      stars: 3,
      amenities: const ['Wifi', 'Breakfast', 'Courtyard'],
      description: 'Heritage-style inn in a walkable old-town neighborhood.',
      imageColor: 0xFF7A3E3E,
    ),
    Hotel(
      id: 'hotel_005',
      name: 'Skyline Business Hotel',
      city: 'Abu Dhabi',
      country: 'UAE',
      pricePerNight: 125,
      rating: 4.4,
      stars: 4,
      amenities: const ['Wifi', 'Gym', 'Meeting rooms'],
      description: 'Business-friendly hotel near the financial district.',
      imageColor: 0xFF334155,
    ),
    Hotel(
      id: 'hotel_006',
      name: 'Corniche Seaside Suites',
      city: 'Abu Dhabi',
      country: 'UAE',
      pricePerNight: 168,
      rating: 4.6,
      stars: 5,
      amenities: const ['Pool', 'Spa', 'Wifi', 'Sea view'],
      description: 'Suite hotel on the corniche with private balcony views.',
      imageColor: 0xFF0E7490,
    ),
    Hotel(
      id: 'hotel_007',
      name: 'Garden Court Residences',
      city: 'Sharjah',
      country: 'UAE',
      pricePerNight: 84,
      rating: 4.1,
      stars: 3,
      amenities: const ['Wifi', 'Kitchenette', 'Parking'],
      description: 'Apartment-style stay with garden courtyards for families.',
      imageColor: 0xFF3F6212,
    ),
    Hotel(
      id: 'hotel_008',
      name: 'Harbor View Hotel',
      city: 'Sharjah',
      country: 'UAE',
      pricePerNight: 110,
      rating: 4.4,
      stars: 4,
      amenities: const ['Pool', 'Wifi', 'Restaurant'],
      description: 'Modern hotel overlooking the harbor and cultural district.',
      imageColor: 0xFF5B21B6,
    ),
  ];

  static List<Hotel> search(String destination) {
    final query = destination.trim().toLowerCase();
    if (query.isEmpty) {
      return hotels;
    }
    return hotels
        .where(
          (hotel) =>
              hotel.city.toLowerCase().contains(query) ||
              hotel.country.toLowerCase().contains(query) ||
              hotel.name.toLowerCase().contains(query),
        )
        .toList();
  }

  static Hotel byId(String id) {
    return hotels.firstWhere((hotel) => hotel.id == id);
  }
}
