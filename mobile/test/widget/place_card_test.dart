import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuhiihve/core/theme/app_theme.dart';
import 'package:yuhiihve/core/widgets/ui_kit.dart';
import 'package:yuhiihve/features/places/data/models/place.dart';
import 'package:yuhiihve/features/places/presentation/widgets/place_card.dart';

/// Зураггүй жишээ газар — тест дотор сүлжээнд хандахгүйн тулд
/// `coverImage` нь null.
Place sample({
  String name = 'Модерн Номадс',
  String category = 'Ресторан',
  double rating = 4.6,
  int ratingCount = 128,
  double? distanceKm = 1.4,
  bool featured = false,
  bool openNow = true,
}) {
  return Place(
    uuid: 'a1b2c3d4-0000-0000-0000-000000000000',
    name: name,
    slug: 'modern-nomads',
    category: category,
    district: 'Сүхбаатар',
    address: 'Сүхбаатар дүүрэг',
    latitude: 47.9188,
    longitude: 106.9176,
    priceLevel: 3,
    ratingAvg: rating,
    ratingCount: ratingCount,
    distanceKm: distanceKm,
    isFeatured: featured,
    isOpenNow: openNow,
    favoriteCount: 42,
    rank: 1,
  );
}

/// Утасны дэлгэцийн өргөнд виджетийг байрлуулна.
///
/// `tester.pumpWidget` нь RenderFlex давалт гарвал тестийг унагадаг тул
/// эдгээр тест нь зохиомжийн давалтыг барих зорилготой.
Widget host(Widget child, {double width = 360}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

void main() {
  group('PlaceCard', () {
    testWidgets('үндсэн хэлбэр нь давалтгүй зурагдана', (tester) async {
      await tester.pumpWidget(host(PlaceCard(place: sample())));
      expect(find.text('Модерн Номадс'), findsOneWidget);
      expect(find.text('4.6'), findsOneWidget);
    });

    testWidgets('үйлдлийн мөртэй хэлбэр нь давалтгүй зурагдана', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          PlaceCard(
            place: sample(featured: true),
            showActions: true,
            onFavoriteTap: () {},
            onMapTap: () {},
          ),
        ),
      );
      expect(find.text('Газрын зураг'), findsOneWidget);
      expect(find.text('128 үнэлгээ'), findsOneWidget);
      expect(find.text('Онцлох'), findsOneWidget);
    });

    testWidgets('урт нэр ба урт ангилал нь мөрийг тэсрүүлэхгүй', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          PlaceCard(
            place: sample(
              name: 'Маш урт нэртэй ресторан, кафе ба баарны цогцолбор газар',
              category: 'Монгол үндэсний хоолны газар ба баар',
            ),
            showActions: true,
            onFavoriteTap: () {},
          ),
          width: 320,
        ),
      );
      expect(find.byType(PlaceCard), findsOneWidget);
    });

    testWidgets('байрлалын дугаартай хэлбэр нь зурагдана', (tester) async {
      await tester.pumpWidget(
        host(PlaceCard(place: sample(), showRank: true)),
      );
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('үнэлгээгүй газрыг "Шинэ" гэж харуулна', (tester) async {
      await tester.pumpWidget(
        host(PlaceCard(place: sample(rating: 0, ratingCount: 0))),
      );
      expect(find.text('Шинэ'), findsOneWidget);
    });
  });

  group('PlaceTile', () {
    testWidgets('нарийн хэлбэр нь давалтгүй зурагдана', (tester) async {
      await tester.pumpWidget(
        host(PlaceTile(place: sample()), width: 168),
      );
      expect(find.text('Модерн Номадс'), findsOneWidget);
    });
  });

  group('PlaceRow', () {
    testWidgets('мөр хэлбэр нь давалтгүй зурагдана', (tester) async {
      await tester.pumpWidget(
        host(
          PlaceRow(
            place: sample(),
            trailing: const Icon(Icons.bookmark_rounded),
          ),
        ),
      );
      expect(find.text('Модерн Номадс'), findsOneWidget);
    });
  });

  group('ui_kit', () {
    testWidgets('TonalPill ба SelectChip нь зурагдана', (tester) async {
      await tester.pumpWidget(
        host(
          const Row(
            children: [
              TonalPill(label: 'Нээлттэй', tone: PillTone.green),
              SizedBox(width: 8),
              SelectChip(
                label: 'Кафе',
                selected: true,
                onTap: _noop,
              ),
            ],
          ),
        ),
      );
      expect(find.text('Нээлттэй'), findsOneWidget);
      expect(find.text('Кафе'), findsOneWidget);
    });

    testWidgets('SearchPillBar нь товшигдох хэлбэрээр зурагдана', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(SearchPillBar(hint: 'Хайх…', onTap: () {})),
      );
      expect(find.text('Хайх…'), findsOneWidget);
    });

    testWidgets('categoryIcon нь танихгүй нэрэнд ч утга буцаана', (
      tester,
    ) async {
      expect(categoryIcon('local_cafe'), Icons.local_cafe_rounded);
      expect(categoryIcon('yamar-ch-baihgui'), Icons.place_rounded);
    });
  });
}

void _noop() {}
