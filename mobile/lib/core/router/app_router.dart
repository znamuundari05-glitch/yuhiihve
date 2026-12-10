import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/favorites/presentation/screens/favorites_screen.dart';
import '../../features/map/presentation/screens/map_screen.dart';
import '../../features/places/presentation/screens/explore_screen.dart';
import '../../features/places/presentation/screens/home_screen.dart';
import '../../features/places/presentation/screens/open_now_screen.dart';
import '../../features/places/presentation/screens/place_detail_screen.dart';
import '../../features/places/presentation/screens/suggest_place_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/ranking/presentation/screens/ranking_screen.dart';
import '../../features/reviews/presentation/screens/write_review_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../widgets/app_shell.dart';

class Routes {
  const Routes._();
  static const home = '/';
  static const explore = '/explore';
  static const ranking = '/ranking';
  static const favorites = '/favorites';
  static const profile = '/profile';
  static const search = '/search';
  static const map = '/map';
  static const openNow = '/open-now';
  static const suggestPlace = '/suggest-place';
  static const login = '/login';
  static const register = '/register';
  static String place(String slug) => '/place/$slug';
  static String writeReview(String slug) => '/place/$slug/review';
  static String editPlace(String slug) => '/place/$slug/edit';
}

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.home,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final path = state.matchedLocation;

      // Нэвтрэлт шаардах хуудсууд
      const protected = [Routes.favorites, Routes.profile, Routes.suggestPlace];
      final needsAuth =
          protected.contains(path) ||
          path.endsWith('/review') ||
          path.endsWith('/edit');

      if (needsAuth && auth is Unauthenticated) {
        return '${Routes.login}?from=$path';
      }
      // Нэвтэрсэн хэрэглэгч нэвтрэх хуудас руу орох шаардлагагүй
      if (auth is Authenticated &&
          (path == Routes.login || path == Routes.register)) {
        return Routes.home;
      }
      return null;
    },
    routes: [
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: Routes.home,
            pageBuilder: (c, s) => const NoTransitionPage(child: HomeScreen()),
          ),
          GoRoute(
            path: Routes.favorites,
            pageBuilder: (c, s) =>
                const NoTransitionPage(child: FavoritesScreen()),
          ),
          GoRoute(
            path: Routes.map,
            pageBuilder: (c, s) => const NoTransitionPage(child: MapScreen()),
          ),
          GoRoute(
            path: Routes.explore,
            pageBuilder: (c, s) =>
                const NoTransitionPage(child: ExploreScreen()),
          ),
          GoRoute(
            path: Routes.profile,
            pageBuilder: (c, s) =>
                const NoTransitionPage(child: ProfileScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/place/:slug',
        builder: (context, state) =>
            PlaceDetailScreen(slug: state.pathParameters['slug']!),
        routes: [
          GoRoute(
            path: 'review',
            builder: (context, state) =>
                WriteReviewScreen(slug: state.pathParameters['slug']!),
          ),
          GoRoute(
            path: 'edit',
            builder: (context, state) =>
                SuggestPlaceScreen(editSlug: state.pathParameters['slug']),
          ),
        ],
      ),
      GoRoute(path: Routes.search, builder: (c, s) => const SearchScreen()),
      GoRoute(path: Routes.ranking, builder: (c, s) => const RankingScreen()),
      GoRoute(path: Routes.openNow, builder: (c, s) => const OpenNowScreen()),
      GoRoute(
        path: Routes.suggestPlace,
        builder: (c, s) => const SuggestPlaceScreen(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) =>
            LoginScreen(redirectTo: state.uri.queryParameters['from']),
      ),
      GoRoute(path: Routes.register, builder: (c, s) => const RegisterScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Олдсонгүй')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.explore_off, size: 64),
            const SizedBox(height: 16),
            const Text('Хуудас олдсонгүй'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(Routes.home),
              child: const Text('Нүүр хуудас руу'),
            ),
          ],
        ),
      ),
    ),
  );
});
