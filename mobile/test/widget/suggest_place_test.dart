import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuhiihve/core/theme/app_theme.dart';
import 'package:yuhiihve/features/places/data/models/place.dart';
import 'package:yuhiihve/features/places/presentation/providers/place_providers.dart';
import 'package:yuhiihve/features/places/presentation/screens/suggest_place_screen.dart';

const _categories = <Category>[
  Category(id: 1, name: 'Ресторан', slug: 'restoran', icon: 'restaurant'),
  Category(id: 2, name: 'Кафе', slug: 'kafe', icon: 'local_cafe'),
  Category(
    id: 3,
    name: 'Болзооны газар',
    slug: 'bolzoony-gazar',
    icon: 'favorite',
  ),
];

Widget get _app => ProviderScope(
  overrides: [categoriesProvider.overrideWith((ref) async => _categories)],
  child: MaterialApp(
    theme: AppTheme.light(),
    home: const SuggestPlaceScreen(),
  ),
);

/// Дэлгэцийн хэмжээг тогтооно. Өндөрийг нь уртаар авбал ListView бүх
/// талбараа нэг дор барьж, гүйлгэхгүйгээр шалгах боломжтой.
void sizeView(WidgetTester tester, {double width = 390, double height = 2400}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('Шинэ газар санал болгох', () {
    testWidgets('маягт бүх талбар ба ангиллуудаа зурна', (tester) async {
      sizeView(tester);
      await tester.pumpWidget(_app);
      await tester.pump();

      expect(find.text('Шинэ газар санал болгох'), findsOneWidget);
      expect(find.text('Газрын нэр *'), findsOneWidget);
      expect(find.text('Хаяг *'), findsOneWidget);
      expect(find.text('Байршил *'), findsOneWidget);
      // Ангиллын чипүүд ирсэн эсэх
      expect(find.text('Ресторан'), findsOneWidget);
      expect(find.text('Кафе'), findsOneWidget);
      // Цэг тавиагүй үед заавар харагдана
      expect(find.text('Зураг дээр дарж цэг тавина уу'), findsOneWidget);
    });

    testWidgets('ангилал сонгоогүй бол илгээхэд сануулга гарна', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(_app);
      await tester.pump();

      await tester.tap(find.text('Илгээх'));
      await tester.pump();

      expect(find.text('Ангилал сонгоно уу.'), findsOneWidget);
    });

    testWidgets('ангилал сонгосон ч байршилгүй бол сануулга гарна', (
      tester,
    ) async {
      sizeView(tester);
      await tester.pumpWidget(_app);
      await tester.pump();

      await tester.tap(find.text('Ресторан'));
      await tester.pump();

      await tester.tap(find.text('Илгээх'));
      await tester.pump();

      expect(
        find.text('Газрын зураг дээр байршлыг тэмдэглэнэ үү.'),
        findsOneWidget,
      );
    });

    testWidgets('нарийн дэлгэцэнд маягт давалтгүй зурагдана', (tester) async {
      sizeView(tester, width: 320, height: 2400);
      await tester.pumpWidget(_app);
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
