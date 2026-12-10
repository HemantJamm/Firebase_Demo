import 'package:flutter_test/flutter_test.dart';
import 'package:insight_user/data/hotel_catalog.dart';
import 'package:insight_user/models/hotel.dart';

void main() {
  test('hotel catalog search filters by city', () {
    final dubai = HotelCatalog.search('Dubai');
    expect(dubai, isNotEmpty);
    expect(dubai.every((hotel) => hotel.city == 'Dubai'), isTrue);
  });

  test('search query nights defaults safely', () {
    const query = HotelSearchQuery();
    expect(query.nights, 1);
  });
}
