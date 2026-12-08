import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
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

/// Хэрэглэгчийн өөрийн үүсгэсэн жагсаалтууд.
class PlaceCollection {
  const PlaceCollection({
    required this.uuid,
    required this.name,
    required this.placeCount,
  });

  final String uuid;
  final String name;
  final int placeCount;

  factory PlaceCollection.fromJson(Map<String, dynamic> json) =>
      PlaceCollection(
        uuid: json['uuid'] as String,
        name: json['name'] as String? ?? '',
        placeCount: json['place_count'] as int? ?? 0,
      );
}

final collectionsProvider = FutureProvider<List<PlaceCollection>>((ref) async {
  final client = ref.watch(apiClientProvider);
  final data = await client.get<dynamic>(ApiConfig.myCollections);
  // Энэ эндпойнт жагсаалт эсвэл хуудасласан объект аль нэгийг нь буцааж
  // болзошгүй тул хоёуланг нь зохицуулна.
  final list = data is List ? data : (data['results'] as List? ?? const []);
  return list
      .map((e) => PlaceCollection.fromJson(e as Map<String, dynamic>))
      .toList();
});

/// Хадгалсан дэлгэц — дээр нь хэрэглэгчийн жагсаалтууд, доор нь хадгалсан
/// бүх газар.
class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(favoritesProvider);
          ref.invalidate(collectionsProvider);
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Gap.md,
                    Gap.lg,
                    Gap.md,
                    Gap.lg,
                  ),
                  child: Text(
                    'Хадгалсан',
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
                child: BulletHeading(title: 'Таны жагсаалтууд'),
              ),
            ),
            const SliverToBoxAdapter(child: _CollectionGrid()),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.md,
                  Gap.xl,
                  Gap.md,
                  Gap.md,
                ),
                child: BulletHeading(
                  title: 'Хадгалсан газрууд',
                  count: favorites.valueOrNull?.length,
                ),
              ),
            ),

            favorites.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: Gap.md),
                  child: PlaceCardSkeleton(),
                ),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: Gap.lg),
                  child: ErrorView(
                    message: 'Хадгалсан жагсаалт ачаалагдсангүй.',
                    onRetry: () => ref.invalidate(favoritesProvider),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: Gap.lg),
                      child: EmptyView(
                        icon: Icons.bookmark_border_rounded,
                        message: 'Та одоогоор газар хадгалаагүй байна.',
                        action: FilledButton(
                          onPressed: () => context.go(Routes.explore),
                          child: const Text('Газрууд үзэх'),
                        ),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final place = items[index];
                      return PlaceRow(
                        place: place,
                        onTap: () => context.push(Routes.place(place.slug)),
                        trailing: IconButton(
                          onPressed: () => _remove(context, ref, place.slug),
                          tooltip: 'Хасах',
                          icon: Icon(
                            Icons.bookmark_rounded,
                            size: 21,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(child: SizedBox(height: Gap.xl)),
          ],
        ),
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

// ---------------------------------------------------------------------------
// Жагсаалтуудын сүлжээ
// ---------------------------------------------------------------------------

class _CollectionGrid extends ConsumerWidget {
  const _CollectionGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collections = ref.watch(collectionsProvider);

    // Жагсаалтууд ачаалагдаагүй ч "Шинэ жагсаалт" хавтанг үргэлж харуулна.
    final items = collections.valueOrNull ?? const <PlaceCollection>[];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: Gap.md,
        crossAxisSpacing: Gap.md,
        childAspectRatio: 1.45,
        children: [
          for (final collection in items)
            _CollectionTile(
              title: collection.name,
              subtitle: '${collection.placeCount} газар',
              icon: Icons.place_outlined,
              onTap: () => _comingSoon(context),
            ),
          _NewCollectionTile(onTap: () => _comingSoon(context)),
        ],
      ),
    );
  }

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Жагсаалт засах хэсэг удахгүй нэмэгдэнэ.')),
    );
  }
}

class _CollectionTile extends StatelessWidget {
  const _CollectionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark
          ? theme.colorScheme.surface
          : const Color(0xFFE4E6EA),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.labelSmall),
              const Spacer(),
              Icon(icon, size: 19, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewCollectionTile extends StatelessWidget {
  const _NewCollectionTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.ink,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_circle_outline_rounded,
                  size: 24, color: Colors.white),
              SizedBox(height: 8),
              Text(
                'Шинэ жагсаалт',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
