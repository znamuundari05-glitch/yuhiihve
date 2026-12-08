import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/providers/place_providers.dart';

/// Шилдэг газруудын гарын авлага.
///
/// Жагсаалт биш, нийтлэл шиг харагдана: дугаарласан оруулга бүр том зурагтай.
class RankingScreen extends ConsumerStatefulWidget {
  const RankingScreen({super.key});

  @override
  ConsumerState<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends ConsumerState<RankingScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final categories = ref.watch(categoriesProvider);
    final places = ref.watch(topPlacesProvider(_category));

    return Scaffold(
      backgroundColor: isDark ? null : AppTheme.paper,
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(topPlacesProvider(_category)),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.sm, Gap.md, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(Routes.home),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Буцах',
                      ),
                      const SizedBox(width: Gap.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Eyebrow('Гарын авлага'),
                            const SizedBox(height: 4),
                            Text(
                              'Үнэлгээ сайн',
                              style: theme.textTheme.headlineSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: Gap.md),
                child: SizedBox(
                  height: 42,
                  child: categories.maybeWhen(
                    data: (items) => ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                      children: [
                        CategoryChip(
                          label: 'Бүгд',
                          icon: Icons.explore_rounded,
                          tone: CategoryTone.all,
                          selected: _category == null,
                          onTap: () => setState(() => _category = null),
                        ),
                        for (final category in items) ...[
                          const SizedBox(width: Gap.sm),
                          CategoryChip(
                            label: category.name,
                            icon: categoryIcon(category.icon),
                            tone: CategoryTone.forIcon(category.icon),
                            selected: _category == category.slug,
                            onTap: () =>
                                setState(() => _category = category.slug),
                          ),
                        ],
                      ],
                    ),
                    orElse: () => const SizedBox.shrink(),
                  ),
                ),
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
                    message: 'Жагсаалт ачаалж чадсангүй.',
                    onRetry: () =>
                        ref.invalidate(topPlacesProvider(_category)),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(top: Gap.xl),
                      child: EmptyView(
                        icon: Icons.workspace_premium_outlined,
                        message: 'Энэ ангилалд газар алга байна.',
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, 0),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.xl),
                    itemBuilder: (context, index) => _GuideEntry(
                      place: items[index],
                      position: index + 1,
                      onTap: () =>
                          context.push(Routes.place(items[index].slug)),
                    ),
                  ),
                );
              },
            ),

            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(Gap.md, Gap.xl, Gap.md, Gap.xl),
                child: _RankingExplainer(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Нэг оруулга
// ---------------------------------------------------------------------------

class _GuideEntry extends StatelessWidget {
  const _GuideEntry({
    required this.place,
    required this.position,
    required this.onTap,
  });

  final Place place;
  final int position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: place.coverImage != null
                  ? AppNetworkImage(url: place.coverImage!)
                  : ColoredBox(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.restaurant_rounded,
                        size: 44,
                        color: theme.colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.35),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: Gap.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                position.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 26,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -0.5,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 18,
                height: 1,
                color: theme.colorScheme.outlineVariant,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Eyebrow(
                  place.category.isEmpty ? 'Газар' : place.category,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            place.name,
            style: theme.textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: AppTheme.star,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    place.ratingLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (place.ratingCount > 0)
                    Text(
                      ' (${place.ratingCount})',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
              Text(place.priceLabel, style: theme.textTheme.bodySmall),
              if (place.district.isNotEmpty)
                Text(place.district, style: theme.textTheme.bodySmall),
              if (place.isOpenNow)
                Text(
                  'Нээлттэй',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppTheme.open(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          if (place.shortDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              place.shortDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}

/// Рэнк хэрхэн тогтдогийг тайлбарлах тэмдэглэл — хэрэглэгчийн итгэлд чухал.
class _RankingExplainer extends StatelessWidget {
  const _RankingExplainer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Жагсаалтын үндсэн хэсэг'),
          const SizedBox(height: 8),
          Text(
            'Байр нь үнэлгээний чанар, тоо хэмжээ, сүүлийн үеийн идэвхийг '
            'нийлүүлж тооцогддог. Цөөн үнэлгээтэй газар дээш харайхгүй. '
            '"Онцлох" тэмдэг нь оноонд нөлөөлөхгүй.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
