import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/firebase_bootstrap.dart';
import '../data/catalog.dart';
import '../models/demo_user.dart';
import '../models/hotel.dart';
import '../services/analytics_service.dart';

final firebaseRuntimeProvider = FutureProvider<FirebaseRuntime>((ref) {
  return initializeFirebase();
});

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  final runtime = ref.watch(firebaseRuntimeProvider).requireValue;
  final service = AnalyticsService(
    firestoreReady: runtime.firestoreReady,
    analyticsReady: runtime.analyticsReady,
  );
  ref.onDispose(service.dispose);
  return service;
});

final sessionReadyProvider = FutureProvider<void>((ref) async {
  final service = ref.watch(analyticsServiceProvider);
  final user = ref.read(sessionProvider);
  await service.startSession(user);
});

/// Live admin sync preference (persisted). When true, events flush to Firestore
/// as they happen; when false, they flush on app exit/start (or manual upload).
final liveAdminSyncProvider =
    NotifierProvider<LiveAdminSyncController, bool>(LiveAdminSyncController.new);

class LiveAdminSyncController extends Notifier<bool> {
  @override
  bool build() {
    final service = ref.watch(analyticsServiceProvider);
    // Seed from service (prefs load happens in startSession / ensurePrefsLoaded).
    Future.microtask(() async {
      await service.ensurePrefsLoaded();
      if (ref.mounted) {
        state = service.liveAdminSync;
      }
    });
    final sub = service.watchLiveAdminSync().listen((value) {
      state = value;
    });
    ref.onDispose(sub.cancel);
    return service.liveAdminSync;
  }

  Future<void> setEnabled(bool enabled) async {
    final service = ref.read(analyticsServiceProvider);
    await service.setLiveAdminSync(enabled);
    state = enabled;
  }
}

class SessionController extends Notifier<DemoUser> {
  @override
  DemoUser build() => Catalog.users.first;

  void select(DemoUser user) {
    state = user;
    ref.read(analyticsServiceProvider).updateUser(user);
  }

  void setPlatform(String platform) {
    state = state.copyWith(platform: platform);
    ref.read(analyticsServiceProvider).updateUser(state);
  }

  void setTier(String tier) {
    state = state.copyWith(tier: tier);
    ref.read(analyticsServiceProvider).updateUser(state);
  }
}

final sessionProvider = NotifierProvider<SessionController, DemoUser>(
  SessionController.new,
);

class BookingDraft {
  const BookingDraft({
    this.query = const HotelSearchQuery(),
    this.hotel,
    this.passenger,
    this.lastBooking,
    this.wishlist = const [],
    this.trips = const [],
  });

  final HotelSearchQuery query;
  final Hotel? hotel;
  final PassengerInfo? passenger;
  final BookingRecord? lastBooking;
  final List<Hotel> wishlist;
  final List<BookingRecord> trips;

  double get totalAmount {
    final selected = hotel;
    if (selected == null) {
      return 0;
    }
    return selected.pricePerNight * query.nights * query.guests.rooms;
  }

  BookingDraft copyWith({
    HotelSearchQuery? query,
    Hotel? hotel,
    PassengerInfo? passenger,
    BookingRecord? lastBooking,
    List<Hotel>? wishlist,
    List<BookingRecord>? trips,
    bool clearHotel = false,
    bool clearPassenger = false,
  }) {
    return BookingDraft(
      query: query ?? this.query,
      hotel: clearHotel ? null : hotel ?? this.hotel,
      passenger: clearPassenger ? null : passenger ?? this.passenger,
      lastBooking: lastBooking ?? this.lastBooking,
      wishlist: wishlist ?? this.wishlist,
      trips: trips ?? this.trips,
    );
  }
}

class BookingController extends Notifier<BookingDraft> {
  @override
  BookingDraft build() {
    final now = DateTime.now();
    final checkIn = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 7),
    );
    final checkOut = checkIn.add(const Duration(days: 2));
    return BookingDraft(
      query: HotelSearchQuery(checkIn: checkIn, checkOut: checkOut),
    );
  }

  void setQuery(HotelSearchQuery query) => state = state.copyWith(query: query);

  void selectHotel(Hotel hotel) => state = state.copyWith(hotel: hotel);

  void setPassenger(PassengerInfo passenger) {
    state = state.copyWith(passenger: passenger);
  }

  void toggleWishlist(Hotel hotel) {
    final exists = state.wishlist.any((item) => item.id == hotel.id);
    final next = exists
        ? state.wishlist.where((item) => item.id != hotel.id).toList()
        : [...state.wishlist, hotel];
    state = state.copyWith(wishlist: next);
  }

  bool isWishlisted(String hotelId) {
    return state.wishlist.any((item) => item.id == hotelId);
  }

  void completeBooking({
    required String paymentStatus,
    required PassengerInfo passenger,
  }) {
    final hotel = state.hotel;
    if (hotel == null) {
      return;
    }
    final record = BookingRecord(
      bookingId: 'bk_${DateTime.now().microsecondsSinceEpoch}',
      hotel: hotel,
      query: state.query,
      passenger: passenger,
      totalAmount: state.totalAmount,
      paymentStatus: paymentStatus,
      createdAt: DateTime.now(),
    );
    final trips = paymentStatus == 'success'
        ? [record, ...state.trips]
        : state.trips;
    state = state.copyWith(
      passenger: passenger,
      lastBooking: record,
      trips: trips,
    );
  }

  void resetFlow() {
    state = state.copyWith(clearHotel: true, clearPassenger: true);
  }
}

final bookingProvider = NotifierProvider<BookingController, BookingDraft>(
  BookingController.new,
);
