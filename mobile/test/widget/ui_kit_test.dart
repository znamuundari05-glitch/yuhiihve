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
    /// Хавтангийн чимэглэлийг барина. Градиент, сүүдэр нь `AnimatedContainer`
    /// дээр сууна.
    BoxDecoration decorationOf(WidgetTester tester) {
      final container = tester.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(CategoryTile),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      return container.decoration! as BoxDecoration;
    }

    testWidgets('өнгөт градиент ба сүүдэртэй зурагдана', (tester) async {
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

      final decoration = decorationOf(tester);
      // Хавтгай нэг өнгө биш — гурван зогсоолтой градиент.
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors.length, 3);
      // Гүн мэдрүүлэх өнгөт сүүдэр.
      expect(decoration.boxShadow, isNotEmpty);
      expect(decoration.boxShadow!.first.color.a, greaterThan(0));
    });

    testWidgets('сонгогдсон хавтан илүү тод, өндөр сүүдэртэй', (tester) async {
      final tone = CategoryTone.forIcon('restaurant');

      Widget tile(bool selected) => host(
        SizedBox(
          height: 84,
          child: CategoryTile(
            label: 'Ресторан',
            icon: Icons.restaurant_rounded,
            tone: tone,
            selected: selected,
            onTap: () {},
          ),
        ),
        width: 84,
      );

      await tester.pumpWidget(tile(false));
      final unselected = decorationOf(tester);

      await tester.pumpWidget(tile(true));
      await tester.pump(const Duration(milliseconds: 200));
      final selected = decorationOf(tester);

      expect(
        selected.boxShadow!.first.blurRadius,
        greaterThan(unselected.boxShadow!.first.blurRadius),
        reason: 'Сонгогдсон хавтан илүү өргөгдсөн харагдана',
      );
      final selectedTop = (selected.gradient! as LinearGradient).colors.last;
      final unselectedTop =
          (unselected.gradient! as LinearGradient).colors.last;
      expect(selectedTop, isNot(unselectedTop));
    });

    testWidgets('дарахад хавтан доошоо суух ба сүүдэр нь намна', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          SizedBox(
            height: 84,
            child: CategoryTile(
              label: 'Ресторан',
              icon: Icons.restaurant_rounded,
              tone: CategoryTone.forIcon('restaurant'),
              selected: true,
              onTap: () {},
            ),
          ),
          width: 84,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      final resting = decorationOf(tester).boxShadow!.first.blurRadius;

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(CategoryTile)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        decorationOf(tester).boxShadow!.first.blurRadius,
        lessThan(resting),
        reason: 'Дарахад сүүдэр намсаж, дарагдсан мэдрэмж өгнө',
      );

      await gesture.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(decorationOf(tester).boxShadow!.first.blurRadius, resting);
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
