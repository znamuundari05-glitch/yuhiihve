import 'package:flutter_test/flutter_test.dart';
import 'package:yuhiihve/features/places/data/models/place.dart';

void main() {
  group('Place.fromJson', () {
    test('backend-ийн хариуг зөв задална', () {
      final place = Place.fromJson({
        'uuid': 'a1b2c3d4-0000-0000-0000-000000000000',
        'name': 'Модерн Номадс',
        'slug': 'modern-nomads',
        'short_description': 'Монгол хоол',
        'category': 'Ресторан',
        'category_slug': 'restoran',
        'cuisines': ['Монгол', 'Европ'],
        'district': 'Сүхбаатар',
        'address': 'Сүхбаатар дүүрэг',
        // DRF DecimalField-ийг мөр болгон буцаадаг
        'latitude': '47.918800',
        'longitude': '106.917600',
        'price_level': 3,
        'rating_avg': '4.55',
        'rating_count': 128,
        'favorite_count': 42,
        'is_verified': true,
      });

      expect(place.name, 'Модерн Номадс');
      expect(place.latitude, closeTo(47.9188, 0.0001));
      expect(place.ratingAvg, closeTo(4.55, 0.001));
      expect(place.cuisines, ['Монгол', 'Европ']);
      expect(place.isVerified, isTrue);
    });

    test('дутуу талбаруудад унахгүй', () {
      final place = Place.fromJson({
        'uuid': 'x',
        'name': 'Шинэ газар',
        'slug': 'shine-gazar',
        'latitude': 47.9,
        'longitude': 106.9,
        'rating_avg': 0,
        'rating_count': 0,
        'price_level': 2,
        'district': '',
        'address': '',
        'category': '',
      });

      expect(place.cuisines, isEmpty);
      expect(place.coverImage, isNull);
      expect(place.isFavorited, isFalse);
    });
  });

  group('Харагдах текст', () {
    Place build({
      int priceLevel = 2,
      double rating = 4.2,
      int count = 10,
      double? distance,
    }) {
      return Place(
        uuid: 'u',
        name: 'n',
        slug: 's',
        category: 'c',
        district: 'd',
        address: 'a',
        latitude: 0,
        longitude: 0,
        priceLevel: priceLevel,
        ratingAvg: rating,
        ratingCount: count,
        distanceKm: distance,
      );
    }

    test('үнийн түвшнийг ₮ тэмдгээр харуулна', () {
      expect(build(priceLevel: 1).priceLabel, '₮');
      expect(build(priceLevel: 4).priceLabel, '₮₮₮₮');
    });

    test('үнэлгээгүй газрыг "Шинэ" гэж тэмдэглэнэ', () {
      expect(build(count: 0).ratingLabel, 'Шинэ');
      expect(build(rating: 4.26, count: 5).ratingLabel, '4.3');
    });

    test('1 км-ээс бага зайг метрээр харуулна', () {
      expect(build(distance: 0.45).distanceLabel, '450 м');
      expect(build(distance: 2.37).distanceLabel, '2.4 км');
      expect(build().distanceLabel, '');
    });
  });

  test('copyWith нь зөвхөн заасан талбарыг солино', () {
    final place = Place(
      uuid: 'u',
      name: 'Тест',
      slug: 's',
      category: 'c',
      district: 'd',
      address: 'a',
      latitude: 1,
      longitude: 2,
      priceLevel: 2,
      ratingAvg: 4,
      ratingCount: 3,
      favoriteCount: 7,
      isFavorited: false,
    );

    final updated = place.copyWith(isFavorited: true, favoriteCount: 8);

    expect(updated.isFavorited, isTrue);
    expect(updated.favoriteCount, 8);
    expect(updated.name, 'Тест');
    expect(updated.ratingAvg, 4);
  });
}
