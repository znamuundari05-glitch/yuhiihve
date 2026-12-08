import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../data/models/place.dart';
import '../providers/place_providers.dart';

/// Яг одоо нээлттэй байгаа газрууд. Ангиллаар нарийсгаж болно.
final openNowProvider = FutureProvider.family<List<Place>, String?>((
  ref,
  category,
) async {
  final paged = await ref
      .watch(placeRepositoryProvider)
      .list(openNow: true, category: category);
  return paged.results;
});

/// "Одоо нээлттэй" дэлгэц — ногоон толгойтой, эхний газар нь том картаар.
class OpenNowScreen extends ConsumerStatefulWidget {
  const OpenNowScreen({super.key});

  @override
  ConsumerState<OpenNowScreen> createState() => _OpenNowScreenState();
}

class _OpenNowScreenState extends ConsumerState<OpenNowScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(openNowProvider(_category));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(openNowProvider(_category)),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _GreenHeader(
                selected: _category,
                onSelect: (slug) => setState(() => _category = slug),
              ),
            ),
            places.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(Gap.md),
                  child: PlaceCardSkeleton(),
                ),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: Gap.xl),
                  child: ErrorView(
                    message: 'Нээлттэй газруудыг ачаалж чадсангүй.',
                    onRetry: () =>
                        ref.invalidate(openNowProvider(_category)),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: Gap.xl),
                      child: EmptyView(
                        icon: Icons.schedule_rounded,
                        message:
                            'Энэ ангилалд яг одоо нээлттэй газар алга байна.',
                      ),
                    ),
                  );
                }

                final hero = items.first;
                final rest = items.skip(1).toList();

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _HeroOpenCard(
                          place: hero,
                          onTap: () => context.push(Routes.place(hero.slug)),
                        ),
                      ),
                      if (rest.isNotEmpty) ...[
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(2, Gap.lg, 0, Gap.md),
                            child: Eyebrow('Нэмэлт нээлттэй газрууд'),
                          ),
                        ),
                        SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: Gap.md,
                                crossAxisSpacing: Gap.md,
                                childAspectRatio: 0.74,
                              ),
                          itemCount: rest.length,
                          itemBuilder: (context, index) => _OpenGridCard(
                            place: rest[index],
                            onTap: () =>
                                context.push(Routes.place(rest[index].slug)),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(
                        child: SizedBox(height: Gap.xl),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ногоон толгой
// ---------------------------------------------------------------------------

class _GreenHeader extends ConsumerWidget {
  const _GreenHeader({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppTheme.brandGreen,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.sm, Gap.md, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: Colors.white,
                    tooltip: 'Буцах',
                  ),
                  const Spacer(),
                  Text(
                    time,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
              child: Eyebrow('Шууд', color: Colors.white70),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.md, 7, Gap.md, 0),
              child: Text(
                'Одоо нээлттэй',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: Gap.md),
            SizedBox(
              height: 40,
              child: categories.maybeWhen(
                data: (items) => ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                  children: [
                    _GreenChip(
                      label: 'Бүгд',
                      icon: Icons.explore_rounded,
                      selected: selected == null,
                      onTap: () => onSelect(null),
                    ),
                    for (final category in items) ...[
                      const SizedBox(width: Gap.sm),
                      _GreenChip(
                        label: category.name,
                        icon: categoryIcon(category.icon),
                        selected: selected == category.slug,
                        onTap: () => onSelect(category.slug),
                      ),
                    ],
                  ],
                ),
                orElse: () => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: Gap.md),
          ],
        ),
      ),
    );
  }
}

/// Ногоон толгой дээрх chip. Сонгогдвол цагаан дэвсгэртэй болно.
class _GreenChip extends StatelessWidget {
  const _GreenChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppTheme.brandGreen : Colors.white;

    return Material(
      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(30),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  color: fg,
                  fontSize: 12.5,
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

// ---------------------------------------------------------------------------
// Картууд
// ---------------------------------------------------------------------------

class _HeroOpenCard extends StatelessWidget {
  const _HeroOpenCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow(context),
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (place.coverImage != null)
                  AppNetworkImage(url: place.coverImage!)
                else
                  ColoredBox(color: theme.colorScheme.surfaceContainerHighest),

                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color(0xE6000000),
                        Color(0x55000000),
                        Color(0x00000000),
                      ],
                      stops: [0.0, 0.45, 0.78],
                    ),
                  ),
                ),

                Positioned(
                  top: 12,
                  left: 12,
                  child: Row(
                    children: [
                      if (place.isFeatured) ...[
                        const BadgePill(
                          label: 'Онцлох',
                          color: AppTheme.brandAmber,
                          onColor: AppTheme.onAmber,
                          icon: Icons.star_rounded,
                        ),
                        const SizedBox(width: 6),
                      ],
                      const BadgePill(
                        label: 'Нээлттэй',
                        color: AppTheme.brandGreen,
                        onColor: Colors.white,
                        icon: Icons.schedule_rounded,
                      ),
                    ],
                  ),
                ),

                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (place.category.isNotEmpty)
                        Text(
                          place.category,
                          style: const TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const SizedBox(height: 5),
                      Text(
                        place.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 20,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: AppTheme.star,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            place.ratingLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (place.ratingCount > 0)
                            Text(
                              ' (${place.ratingCount})',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                              ),
                            ),
                          if (place.district.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.place_rounded,
                              size: 13,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                place.district,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpenGridCard extends StatelessWidget {
  const _OpenGridCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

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
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (place.coverImage != null)
                      AppNetworkImage(url: place.coverImage!)
                    else
                      ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                      ),
                    const Positioned(
                      top: 8,
                      right: 8,
                      child: BadgePill(
                        label: 'Нээлттэй',
                        color: AppTheme.brandGreen,
                        onColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.name,
                      style: theme.textTheme.titleSmall?.copyWith(fontSize: 14),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (place.category.isNotEmpty)
                          Flexible(
                            child: Text(
                              place.category,
                              style: theme.textTheme.labelSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppTheme.star,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          place.ratingLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
