class Hotel {
  const Hotel({
    required this.id,
    required this.name,
    required this.city,
    required this.country,
    required this.pricePerNight,
    required this.rating,
    required this.stars,
    required this.amenities,
    required this.description,
    required this.imageColor,
  });

  final String id;
  final String name;
  final String city;
  final String country;
  final double pricePerNight;
  final double rating;
  final int stars;
  final List<String> amenities;
  final String description;
  final int imageColor;

  String get location => '$city, $country';
}

class GuestCount {
  const GuestCount({this.adults = 2, this.children = 0, this.rooms = 1});

  final int adults;
  final int children;
  final int rooms;

  int get totalGuests => adults + children;

  GuestCount copyWith({int? adults, int? children, int? rooms}) {
    return GuestCount(
      adults: adults ?? this.adults,
      children: children ?? this.children,
      rooms: rooms ?? this.rooms,
    );
  }
}

class HotelSearchQuery {
  const HotelSearchQuery({
    this.destination = 'Dubai',
    this.checkIn,
    this.checkOut,
    this.guests = const GuestCount(),
  });

  final String destination;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final GuestCount guests;

  int get nights {
    final start = checkIn;
    final end = checkOut;
    if (start == null || end == null) {
      return 1;
    }
    final diff = end.difference(start).inDays;
    return diff < 1 ? 1 : diff;
  }

  HotelSearchQuery copyWith({
    String? destination,
    DateTime? checkIn,
    DateTime? checkOut,
    GuestCount? guests,
  }) {
    return HotelSearchQuery(
      destination: destination ?? this.destination,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      guests: guests ?? this.guests,
    );
  }
}

class PassengerInfo {
  const PassengerInfo({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  String get fullName => '$firstName $lastName';
}

class BookingRecord {
  const BookingRecord({
    required this.bookingId,
    required this.hotel,
    required this.query,
    required this.passenger,
    required this.totalAmount,
    required this.paymentStatus,
    required this.createdAt,
  });

  final String bookingId;
  final Hotel hotel;
  final HotelSearchQuery query;
  final PassengerInfo passenger;
  final double totalAmount;
  final String paymentStatus;
  final DateTime createdAt;

  bool get isSuccess => paymentStatus == 'success';
}
