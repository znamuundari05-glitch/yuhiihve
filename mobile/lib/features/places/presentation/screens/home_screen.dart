import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/place.dart';
import '../providers/place_providers.dart';
import '../widgets/place_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(featuredPlacesProvider);
          ref.invalidate(trendingPlacesProvider);
          ref.invalidate(categoriesProvider);
        },
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _Greeting()),
            const SliverToBoxAdapter(child: _SearchBar()),
            const SliverToBoxAdapter(child: _CategoryRow()),

            const SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Онцлох газрууд',
                subtitle: 'Бидний сонгосон',
              ),
            ),
            SliverToBoxAdapter(
              child: _Carousel(provider: featuredPlacesProvider),
            ),

            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Энэ долоо хоногт',
                subtitle: 'Хамгийн их яригдаж буй',
                onSeeAll: () => context.go(Routes.ranking),
              ),
            ),
            SliverToBoxAdapter(
              child: _Carousel(provider: trendingPlacesProvider),
            ),

            const SliverToBoxAdapter(child: _DateSpotBanner()),
            const SliverToBoxAdapter(child: SizedBox(height: Gap.xl)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Дээд хэсэг
// ---------------------------------------------------------------------------

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final hour = DateTime.now().hour;

    final (greeting, emoji) = switch (hour) {
      >= 5 && < 11 => ('Өглөөний мэнд', '☀️'),
      >= 11 && < 17 => ('Өдрийн мэнд', '🌤'),
      >= 17 && < 22 => ('Оройн мэнд', '🌆'),
      _ => ('Сайн байна уу', '🌙'),
    };

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, Gap.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greeting $emoji',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user == null
                        ? 'Өнөөдөр юу хийх вэ?'
                        : '${user.displayName}, юу хийх вэ?',
                    style: theme.textTheme.headlineSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.sm),
            _RoundIconButton(
              icon: Icons.map_outlined,
              tooltip: 'Газрын зураг',
              onTap: () => context.push(Routes.map),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          onPressed: onTap,
          tooltip: tooltip,
          icon: Icon(icon, color: theme.colorScheme.primary),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.lg),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppTheme.softShadow(context),
        ),
        child: Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push(Routes.search),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ресторан, кафе, хоол хайх…',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ангилал
// ---------------------------------------------------------------------------

class _CategoryRow extends ConsumerWidget {
  const _CategoryRow();

  /// Backend-ээс ирсэн icon нэрийг Flutter-ийн IconData руу хөрвүүлнэ.
  static const _icons = <String, IconData>{
    'restaurant': Icons.restaurant_rounded,
    'local_cafe': Icons.local_cafe_rounded,
    'sports_bar': Icons.sports_bar_rounded,
    'favorite': Icons.favorite_rounded,
    'outdoor_grill': Icons.outdoor_grill_rounded,
    'cake': Icons.cake_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);

    return SizedBox(
      height: 104,
      child: categories.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => const SizedBox.shrink(),
        data: (items) => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final category = items[index];
            return _CategoryTile(
              label: category.name,
              icon: _icons[category.icon] ?? Icons.place_rounded,
              onTap: () {
                ref.read(placeFilterProvider.notifier).state = PlaceFilter(
                  category: category.slug,
                );
                context.go(Routes.explore);
              },
            );
          },
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 84,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.softShadow(context),
            ),
            child: Material(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(
                  width: 62,
                  height: 62,
                  child: Icon(icon, color: theme.colorScheme.primary, size: 26),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Хэсгийн гарчиг ба карусель
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.subtitle, this.onSeeAll});

  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.sm, Gap.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 1),
                Text(title, style: theme.textTheme.titleLarge),
              ],
            ),
          ),
          if (onSeeAll != null)
            TextButton(onPressed: onSeeAll, child: const Text('Бүгд')),
        ],
      ),
    );
  }
}

class _Carousel extends ConsumerWidget {
  const _Carousel({required this.provider});

  final FutureProvider<List<Place>> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final places = ref.watch(provider);

    return SizedBox(
      height: 318,
      child: places.when(
        loading: () => ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(width: Gap.md),
          itemBuilder: (_, _) =>
              const SizedBox(width: 268, child: PlaceCardSkeleton()),
        ),
        error: (e, _) => ErrorView(
          message: 'Мэдээлэл ачаалж чадсангүй.',
          onRetry: () => ref.invalidate(provider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyView(message: 'Одоогоор газар алга байна.');
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Gap.md),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: Gap.md),
            itemBuilder: (context, index) {
              final place = items[index];
              return SizedBox(
                width: 268,
                child: PlaceCard(
                  place: place,
                  fillHeight: true,
                  onTap: () => context.push(Routes.place(place.slug)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// "Эхний болзоонд" хэсэг рүү хөтлөх дулаахан баннер.
class _DateSpotBanner extends ConsumerWidget {
  const _DateSpotBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xl, Gap.md, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: AppTheme.softShadow(context),
        ),
        child: Material(
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          color: theme.colorScheme.surface,
          child: InkWell(
            onTap: () {
              ref.read(placeFilterProvider.notifier).state = const PlaceFilter(
                dateSpot: true,
              );
              context.go(Routes.explore);
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withValues(alpha: 0.10),
                    AppTheme.brandAmber.withValues(alpha: 0.14),
                  ],
                ),
              ),
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Text('🕯️', style: TextStyle(fontSize: 30)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Эхний болзоонд',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Романтик орчин, тусгаарлагдсан ширээтэй газрууд',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
