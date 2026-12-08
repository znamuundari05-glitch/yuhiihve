import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/place.dart';
import '../providers/place_providers.dart';
import '../widgets/place_card.dart';

/// Нүүр хуудас.
///
/// Дээрээс доош: мэндчилгээ ба цагийн тэмдэг, хайлтын мөр, өнгөт шүүлтүүрүүд,
/// онцлох газрын том карусель, дараа нь сэдэвчилсэн хэвтээ хэсгүүд.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(featuredPlacesProvider);
          ref.invalidate(trendingPlacesProvider);
          ref.invalidate(topPlacesProvider(null));
          ref.invalidate(categoriesProvider);
        },
        child: CustomScrollView(
          slivers: const [
            SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(child: _QuickFilters()),
            SliverToBoxAdapter(child: _FeaturedCarousel()),
            SliverToBoxAdapter(child: _GuideCard()),
            SliverToBoxAdapter(
              child: _TileSection(
                title: 'Шилдэг үнэлгээтэй',
                icon: Icons.workspace_premium_rounded,
                source: _TileSource.top,
              ),
            ),
            SliverToBoxAdapter(
              child: _TileSection(
                title: 'Энэ долоо хоногт',
                icon: Icons.local_fire_department_rounded,
                source: _TileSource.trending,
              ),
            ),
            SliverToBoxAdapter(child: _CategoryStrip()),
            SliverToBoxAdapter(child: SizedBox(height: Gap.xl)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Дээд хэсэг — мэндчилгээ, цаг, хайлт
// ---------------------------------------------------------------------------

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    user == null ? 'Сайн уу!' : '${user.displayName}!',
                    style: theme.textTheme.headlineMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: Gap.sm),
                const _ClockPill(),
              ],
            ),
            const SizedBox(height: Gap.md),
            SearchPillBar(
              hint: 'Ресторан, кафе, хоол хайх…',
              onTap: () => context.push(Routes.search),
            ),
          ],
        ),
      ),
    );
  }
}

/// Баруун дээд булангийн цаг — MonLok-д цаг агаар байдаг хэсэг.
///
/// Цаг агаарын эх сурвалж байхгүй тул оронд нь одоогийн цаг ба өдөр/шөнийн
/// тэмдгийг харуулав. Хуурамч температур харуулахаас татгалзав.
class _ClockPill extends StatelessWidget {
  const _ClockPill();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isDay = now.hour >= 6 && now.hour < 19;
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            size: 15,
            color: isDay
                ? AppTheme.brandAmber
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            time,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Өнгөт шүүлтүүрүүд
// ---------------------------------------------------------------------------

class _QuickFilters extends ConsumerWidget {
  const _QuickFilters();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openExplore(PlaceFilter filter) {
      ref.read(placeFilterProvider.notifier).state = filter;
      context.go(Routes.explore);
    }

    return Padding(
      padding: const EdgeInsets.only(top: Gap.md),
      child: SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          children: [
            TonalPill(
              label: 'Нээлттэй',
              tone: PillTone.green,
              icon: Icons.schedule_rounded,
              onTap: () => context.push(Routes.openNow),
            ),
            const SizedBox(width: Gap.sm),
            TonalPill(
              label: 'Үнэлгээ сайн',
              tone: PillTone.amber,
              icon: Icons.star_rounded,
              iconColor: AppTheme.brandAmber,
              onTap: () => context.push(Routes.ranking),
            ),
            const SizedBox(width: Gap.sm),
            TonalPill(
              label: 'Ойролцоо',
              tone: PillTone.blue,
              icon: Icons.near_me_rounded,
              onTap: () => context.go(Routes.map),
            ),
            const SizedBox(width: Gap.sm),
            TonalPill(
              label: 'Болзоонд',
              tone: PillTone.rose,
              icon: Icons.local_fire_department_rounded,
              onTap: () => openExplore(const PlaceFilter(dateSpot: true)),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Онцлох газрын карусель
// ---------------------------------------------------------------------------

class _FeaturedCarousel extends ConsumerStatefulWidget {
  const _FeaturedCarousel();

  @override
  ConsumerState<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends ConsumerState<_FeaturedCarousel> {
  final _controller = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final places = ref.watch(featuredPlacesProvider);

    return places.when(
      loading: () => const Padding(
        padding: EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, 0),
        child: SizedBox(height: 262, child: PlaceCardSkeleton()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.only(top: Gap.lg),
        child: ErrorView(
          message: 'Онцлох газруудыг ачаалж чадсангүй.',
          onRetry: () => ref.invalidate(featuredPlacesProvider),
        ),
      ),
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(top: Gap.lg),
          child: Column(
            children: [
              SizedBox(
                height: 262,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: items.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _HeroCard(
                      place: items[index],
                      onTap: () =>
                          context.push(Routes.place(items[index].slug)),
                    ),
                  ),
                ),
              ),
              if (items.length > 1) ...[
                const SizedBox(height: 12),
                _Dots(count: items.length, active: _page),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Карусель дэх том карт — зураг дээр нь нэр ба үнэлгээ.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.place, required this.onTap});

  final Place place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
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
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (place.coverImage != null)
                AppNetworkImage(url: place.coverImage!)
              else
                ColoredBox(color: theme.colorScheme.surfaceContainerHighest),

              // Доод талын бараан налалт — цагаан текст уншигдахуйц болгоно
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Color(0xE6000000),
                      Color(0x66000000),
                      Color(0x00000000),
                    ],
                    stops: [0.0, 0.42, 0.75],
                  ),
                ),
              ),

              Positioned(
                top: 12,
                left: 12,
                child: Row(
                  children: [
                    const BadgePill(
                      label: 'Онцлох',
                      color: AppTheme.brandAmber,
                      onColor: AppTheme.onAmber,
                      icon: Icons.star_rounded,
                    ),
                    if (place.isOpenNow) ...[
                      const SizedBox(width: 6),
                      BadgePill(
                        label: 'Нээлттэй',
                        color: AppTheme.open(context),
                        onColor: Colors.white,
                        icon: Icons.schedule_rounded,
                      ),
                    ],
                  ],
                ),
              ),

              Positioned(
                left: 16,
                right: 16,
                bottom: 15,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      place.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontSize: 21,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppTheme.star,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          place.ratingLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (place.category.isNotEmpty) ...[
                          const _WhiteDot(),
                          Flexible(
                            child: Text(
                              place.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                        if (place.distanceKm != null) ...[
                          const _WhiteDot(),
                          Text(
                            place.distanceLabel,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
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
    );
  }
}

class _WhiteDot extends StatelessWidget {
  const _WhiteDot();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 7),
    child: Text(
      '\u00B7',
      style: TextStyle(color: Colors.white54, fontSize: 13),
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 18 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == active
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Гарын авлагын карт
// ---------------------------------------------------------------------------

class _GuideCard extends StatelessWidget {
  const _GuideCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.xl, Gap.md, 0),
      child: Material(
        color: isDark ? theme.colorScheme.surface : AppTheme.paper,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(Routes.ranking),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Eyebrow('Гарын авлага'),
                      const SizedBox(height: 7),
                      Text(
                        'Үнэлгээ сайн газрууд',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Үнэлгээний чанар, тоо ба шинэлэг байдлаар эрэмбэлэв',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Хэвтээ хэсгүүд
// ---------------------------------------------------------------------------

enum _TileSource { top, trending }

class _TileSection extends ConsumerWidget {
  const _TileSection({
    required this.title,
    required this.icon,
    required this.source,
  });

  final String title;
  final IconData icon;
  final _TileSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final places = switch (source) {
      _TileSource.top => ref.watch(topPlacesProvider(null)),
      _TileSource.trending => ref.watch(trendingPlacesProvider),
    };

    return places.maybeWhen(
      // Хоосон бол хэсгийг бүхэлд нь нуух — хоосон гарчиг үлдээхгүй.
      data: (items) => items.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: Gap.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          size: 18,
                          color: theme.colorScheme.onSurface,
                        ),
                        const SizedBox(width: 7),
                        Text(title, style: theme.textTheme.titleMedium),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  SizedBox(
                    height: 182,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) => PlaceTile(
                        place: items[index],
                        onTap: () =>
                            context.push(Routes.place(items[index].slug)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}

// ---------------------------------------------------------------------------
// Ангиллын мөр
// ---------------------------------------------------------------------------

class _CategoryStrip extends ConsumerWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);

    return categories.maybeWhen(
      data: (items) => items.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: Gap.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ангиллаар нь',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.go(Routes.explore),
                          child: const Text('Бүгд'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.sm),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: Gap.sm),
                      itemBuilder: (context, index) {
                        final category = items[index];
                        return CategoryChip(
                          label: category.name,
                          icon: categoryIcon(category.icon),
                          tone: CategoryTone.forIcon(category.icon),
                          onTap: () {
                            ref.read(placeFilterProvider.notifier).state =
                                PlaceFilter(category: category.slug);
                            context.go(Routes.explore);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
      orElse: () => const SizedBox.shrink(),
    );
  }
}
