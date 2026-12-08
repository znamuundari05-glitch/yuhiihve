import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/widgets/place_card.dart';

/// Хадгалсан газруудын жагсаалт.
final favoritesProvider = FutureProvider<List<Place>>((ref) async {
  final client = ref.watch(apiClientProvider);
  final data = await client.get<Map<String, dynamic>>(ApiConfig.favorites);
  return (data['results'] as List)
      .map(
        (e) => Place.fromJson(
          (e as Map<String, dynamic>)['place'] as Map<String, dynamic>,
        ),
      )
      .toList();
});

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Хадгалсан')),
      body: favorites.when(
        loading: () => const ListSkeleton(count: 3),
        error: (e, _) => ErrorView(
          message: 'Хадгалсан жагсаалт ачаалагдсангүй.',
          onRetry: () => ref.invalidate(favoritesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyView(
              icon: Icons.favorite_border,
              message: 'Та одоогоор газар хадгалаагүй байна.',
              action: FilledButton(
                onPressed: () => context.go(Routes.explore),
                child: const Text('Газрууд үзэх'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(favoritesProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(Gap.md),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: Gap.md),
              itemBuilder: (context, index) {
                final place = items[index];
                return PlaceCard(
                  place: place.copyWith(isFavorited: true),
                  onTap: () => context.push(Routes.place(place.slug)),
                  onFavoriteTap: () => _remove(context, ref, place.slug),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, String slug) async {
    try {
      await ref.read(apiClientProvider).post(ApiConfig.toggleFavorite(slug));
      ref.invalidate(favoritesProvider);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Хасаж чадсангүй.')));
    }
  }
}
