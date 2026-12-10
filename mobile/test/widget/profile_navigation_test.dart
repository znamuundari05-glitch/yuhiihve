import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuhiihve/core/router/app_router.dart';
import 'package:yuhiihve/core/theme/app_theme.dart';
import 'package:yuhiihve/features/auth/data/models/app_user.dart';
import 'package:yuhiihve/features/auth/presentation/providers/auth_provider.dart';
import 'package:yuhiihve/features/reviews/data/models/review.dart';
import 'package:yuhiihve/features/reviews/presentation/providers/review_providers.dart';

const _user = AppUser(
  uuid: 'u-1',
  email: 'test@yuhiihve.mn',
  displayName: 'Тест Хэрэглэгч',
);

/// Нэвтрэлтийн төлөвийг шууд тогтоож өгнө — сүлжээ хэрэггүй.
///
/// `AuthNotifier`-ыг өвлөхийн оронд интерфейсийг нь л дуурайна. Ингэснээр
/// жинхэнэ репозитор, токен сан шаардагдахгүй.
class _FakeAuth extends StateNotifier<AuthState> implements AuthNotifier {
  _FakeAuth(super.initial);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Widget _app(AuthState auth) => ProviderScope(
  overrides: [
    authProvider.overrideWith((ref) => _FakeAuth(auth)),
    myReviewsProvider.overrideWith((ref) async => const <Review>[]),
  ],
  child: Consumer(
    builder: (context, ref, _) => MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
    ),
  ),
);

/// `pumpAndSettle` энд ажиллахгүй: нүүр хуудасны shimmer анимаци төгсгөлгүй
/// давтагддаг тул хүрээ дуусдаггүй. Иймд тогтсон хугацаагаар түлхэнэ.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}

void _sizeView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('Профайл таб руу шилжих', () {
    testWidgets('нэвтэрсэн хэрэглэгч профайл руу орно', (tester) async {
      _sizeView(tester);
      await tester.pumpWidget(_app(const Authenticated(_user)));
      await _settle(tester);

      await tester.tap(find.text('Профайл'));
      await _settle(tester);

      expect(find.text('Нэвтэрч орвол хадгалсан газар,\nүнэлгээгээ харах боломжтой.'), findsNothing,
          reason: 'Нэвтэрсэн байхад нэвтрэх санамж гарах ёсгүй');
      expect(find.text('Тест Хэрэглэгч'), findsWidgets,
          reason: 'Профайл дээр хэрэглэгчийн нэр харагдана');
    });

    testWidgets('сесс сэргээж байх үед ч профайл түгжигдэхгүй', (tester) async {
      // Энэ бол бодит тохиолдол: апп нээгдэх үед токеныг шалгаж байхад
      // хэрэглэгч профайл таб дээр дарвал юу болох вэ.
      _sizeView(tester);
      await tester.pumpWidget(_app(const AuthLoading()));
      await _settle(tester);

      await tester.tap(find.text('Профайл'));
      await _settle(tester);

      // Ядаж л профайл хуудас нээгдэх ёстой — товч "юу ч хийхгүй" байж таарахгүй.
      expect(find.byType(AppBar), findsWidgets);
    });
  });
}
