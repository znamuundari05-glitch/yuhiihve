import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuhiihve/core/theme/app_theme.dart';
import 'package:yuhiihve/core/widgets/ui_kit.dart';
import 'package:yuhiihve/features/auth/presentation/widgets/auth_form.dart';

Widget host(Widget child, {double width = 360, Brightness? brightness}) {
  return MaterialApp(
    theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
    home: Scaffold(
      body: Center(child: SizedBox(width: width, child: child)),
    ),
  );
}

void main() {
  group('CategoryTone', () {
    test('ангилал бүр өөрийн өнгөтэй', () {
      final restaurant = CategoryTone.forIcon('restaurant');
      final cafe = CategoryTone.forIcon('local_cafe');
      final bar = CategoryTone.forIcon('sports_bar');

      expect(restaurant.solid, isNot(cafe.solid));
      expect(cafe.solid, isNot(bar.solid));
      // Хар, цагаан биш — өнгөт байх ёстой.
      for (final tone in [restaurant, cafe, bar]) {
        expect(tone.solid, isNot(Colors.black));
        expect(tone.solid, isNot(Colors.white));
      }
    });

    test('танихгүй ангилал саарал өнгө авна, унахгүй', () {
      final unknown = CategoryTone.forIcon('yamar-ch-baihgui');
      expect(unknown.solid, isNotNull);
      expect(unknown.tint, isNotNull);
    });

    test('хар горимд дэвсгэр нь тунгалаг болно', () {
      final light = CategoryTone.forIcon('restaurant');
      final dark = light.forBrightness(Brightness.dark);
      expect(dark.tint, isNot(light.tint));
      expect(light.forBrightness(Brightness.light).tint, light.tint);
    });
  });

  group('CategoryTile', () {
    testWidgets('сонгогдоогүй үед цайвар, сонгогдвол дүүрэн өнгөтэй', (
      tester,
    ) async {
      final tone = CategoryTone.forIcon('restaurant');

      await tester.pumpWidget(
        host(
          SizedBox(
            height: 84,
            child: CategoryTile(
              label: 'Ресторан',
              icon: Icons.restaurant_rounded,
              tone: tone,
              selected: false,
              onTap: () {},
            ),
          ),
          width: 84,
        ),
      );
      expect(find.text('Ресторан'), findsOneWidget);

      final unselected = tester.widget<Material>(
        find.descendant(
          of: find.byType(CategoryTile),
          matching: find.byType(Material),
        ),
      );
      expect(unselected.color, tone.tint);

      await tester.pumpWidget(
        host(
          SizedBox(
            height: 84,
            child: CategoryTile(
              label: 'Ресторан',
              icon: Icons.restaurant_rounded,
              tone: tone,
              selected: true,
              onTap: () {},
            ),
          ),
          width: 84,
        ),
      );
      final selected = tester.widget<Material>(
        find.descendant(
          of: find.byType(CategoryTile),
          matching: find.byType(Material),
        ),
      );
      expect(selected.color, tone.solid);
    });

    testWidgets('урт нэртэй ангилал нарийн хавтанд багтана', (tester) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            height: 80,
            child: CategoryTile(
              label: 'Монгол үндэсний хоолны газар',
              icon: Icons.restaurant_rounded,
              tone: CategoryTone.forIcon('restaurant'),
              selected: false,
              onTap: () {},
            ),
          ),
          width: 78,
        ),
      );
      expect(find.byType(CategoryTile), findsOneWidget);
    });
  });

  group('CategoryChip', () {
    testWidgets('өнгөт chip зурагдана', (tester) async {
      await tester.pumpWidget(
        host(
          CategoryChip(
            label: 'Кафе',
            icon: Icons.local_cafe_rounded,
            tone: CategoryTone.forIcon('local_cafe'),
            onTap: () {},
          ),
        ),
      );
      expect(find.text('Кафе'), findsOneWidget);
    });
  });

  group('Нэвтрэх формын хэсгүүд', () {
    testWidgets('AuthScaffold карт ба хөл хэсгийг зурна', (tester) async {
      await tester.pumpWidget(
        host(
          const SizedBox.shrink(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: AuthScaffold(
            title: 'Тавтай морил',
            subtitle: 'Нэвтэрнэ үү.',
            footer: AuthFooter(
              question: 'Бүртгэлгүй юу?',
              action: 'Бүртгүүлэх',
              onTap: () {},
            ),
            children: [
              AuthField(
                label: 'И-мэйл',
                controller: TextEditingController(),
              ),
              const AuthAlert(message: 'И-мэйл эсвэл нууц үг буруу байна.'),
              AuthSubmitButton(
                label: 'Нэвтрэх',
                busy: false,
                onPressed: () {},
              ),
            ],
          ),
        ),
      );

      expect(find.text('Тавтай морил'), findsOneWidget);
      expect(find.text('И-мэйл'), findsOneWidget);
      expect(
        find.text('И-мэйл эсвэл нууц үг буруу байна.'),
        findsOneWidget,
      );
      expect(find.text('Нэвтрэх'), findsOneWidget);
      expect(find.text('Бүртгүүлэх'), findsOneWidget);
    });

    testWidgets('ачаалж байхад товч идэвхгүй болж эргэлддэг', (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        host(
          AuthSubmitButton(
            label: 'Нэвтрэх',
            busy: true,
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Нэвтрэх'), findsNothing);

      // Ачаалж байхад дарахад юу ч болохгүй.
      await tester.tap(find.byType(AuthSubmitButton));
      await tester.pump();
      expect(taps, 0);

      await tester.pumpWidget(
        host(
          AuthSubmitButton(
            label: 'Нэвтрэх',
            busy: false,
            onPressed: () => taps++,
          ),
        ),
      );
      expect(find.text('Нэвтрэх'), findsOneWidget);
      await tester.tap(find.byType(AuthSubmitButton));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('нарийн дэлгэцэнд форм давалтгүй зурагдана', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: AuthScaffold(
            title: 'Бүртгүүлэх',
            subtitle: 'Хэдхэн секунд.',
            footer: AuthFooter(
              question: 'Бүртгэлтэй юу?',
              action: 'Нэвтрэх',
              onTap: () {},
            ),
            children: [
              AuthField(label: 'Нэр', controller: TextEditingController()),
              AuthField(
                label: 'Нууц үг давтах',
                controller: TextEditingController(),
                obscure: true,
                suffix: ObscureToggle(obscured: true, onToggle: () {}),
              ),
            ],
          ),
        ),
      );
      expect(find.text('Бүртгүүлэх'), findsOneWidget);
    });
  });
}
