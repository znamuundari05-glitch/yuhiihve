import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../providers/place_providers.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/place_card.dart';

/// Ангиллын дэлгэц — дээр нь ангиллын сүлжээ, доор нь газруудын жагсаалт.
///
/// Жагсаалт нь тасралтгүй гүйлгэлттэй: доод ирмэгт ойртоход дараагийн хуудас
/// нэмэгдэнэ.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  /// Доод ирмэгээс 400px-ийн зайд ойртвол дараагийн хуудсыг урьдчилж ачаална.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(placeListProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(placeListProvider);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(placeListProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            const SliverToBoxAdapter(child: _Greeting()),
            const SliverToBoxAdapter(child: _CategoryGrid()),
            SliverToBoxAdapter(
              child: _FilterRow(onOpenSheet: _openFilters),
            ),
            SliverToBoxAdapter(child: _ResultCount(state: state)),
            ..._buildBody(state),
            const SliverToBoxAdapter(child: SizedBox(height: Gap.xl)),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(PlaceListState state) {
    final filter = ref.watch(placeFilterProvider);

    if (state.isLoading && state.places.isEmpty) {
      return [
        const SliverPadding(
          padding: EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
          sliver: SliverToBoxAdapter(child: PlaceCardSkeleton()),
        ),
      ];
    }

    if (state.error != null && state.places.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Gap.xl),
            child: ErrorView(
              message: 'Жагсаалт ачаалж чадсангүй.',
              onRetry: () => ref.read(placeListProvider.notifier).refresh(),
            ),
          ),
        ),
      ];
    }

    if (state.places.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Gap.xl),
            child: EmptyView(
              message: 'Шүүлтүүрт тохирох газар олдсонгүй.',
              action: filter.isEmpty
                  ? null
                  : OutlinedButton(
                      onPressed: () =>
                          ref.read(placeFilterProvider.notifier).state =
                              const PlaceFilter(),
                      child: const Text('Шүүлтүүр цэвэрлэх'),
                    ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
        sliver: SliverList.separated(
          itemCount: state.places.length + (state.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: Gap.md),
          itemBuilder: (context, index) {
            if (index >= state.places.length) {
              return const Padding(
                padding: EdgeInsets.all(Gap.md),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final place = state.places[index];
            return PlaceCard(
              place: place,
              showActions: true,
              onTap: () => context.push(Routes.place(place.slug)),
              onFavoriteTap: () => _toggleFavorite(place.slug),
              onMapTap: () => context.go(Routes.map),
            );
          },
        ),
      ),
    ];
  }

  Future<void> _toggleFavorite(String slug) async {
    try {
      await ref.read(placeListProvider.notifier).toggleFavorite(slug);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хадгалж чадсангүй. Нэвтэрсэн эсэхээ шалгана уу.'),
        ),
      );
    }
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FilterSheet(),
    );
  }
}

// ---------------------------------------------------------------------------
// Мэндчилгээ
// ---------------------------------------------------------------------------

class _Greeting extends StatelessWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hour = DateTime.now().hour;

    final (greeting, icon) = switch (hour) {
      >= 5 && < 11 => ('Өглөөний мэнд!', Icons.wb_sunny_rounded),
      >= 11 && < 17 => ('Өдрийн мэнд!', Icons.wb_cloudy_rounded),
      >= 17 && < 22 => ('Оройн мэнд!', Icons.wb_twilight_rounded),
      _ => ('Сайхан амраарай!', Icons.nightlight_round),
    };

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, Gap.md, 0),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppTheme.brandAmber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(greeting, style: theme.textTheme.titleLarge),
            ),
            CircleIconButton(
              icon: Icons.search_rounded,
              tooltip: 'Хайх',
              onTap: () => context.push(Routes.search),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ангиллын сүлжээ
// ---------------------------------------------------------------------------

class _CategoryGrid extends ConsumerWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final filter = ref.watch(placeFilterProvider);

    return categories.maybeWhen(
      data: (items) {
        final tiles = <Widget>[
          CategoryTile(
            label: 'Бүгд',
            icon: Icons.explore_rounded,
            tone: CategoryTone.all,
            selected: filter.category == null,
            onTap: () => ref.read(placeFilterProvider.notifier).state = filter
                .copyWith(category: null),
          ),
          for (final category in items)
            CategoryTile(
              label: category.name,
              icon: categoryIcon(category.icon),
              tone: CategoryTone.forIcon(category.icon),
              selected: filter.category == category.slug,
              onTap: () => ref.read(placeFilterProvider.notifier).state = filter
                  .copyWith(category: category.slug),
            ),
        ];

        return Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.92,
            children: tiles,
          ),
        );
      },
      orElse: () => const SizedBox(height: Gap.md),
    );
  }
}

// ---------------------------------------------------------------------------
// Шүүлтүүрийн мөр
// ---------------------------------------------------------------------------

class _FilterRow extends ConsumerWidget {
  const _FilterRow({required this.onOpenSheet});

  final VoidCallback onOpenSheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(placeFilterProvider);
    final notifier = ref.read(placeFilterProvider.notifier);
    final green = AppTheme.open(context);

    final isTopRated = filter.ratingMin != null && filter.ratingMin! >= 4.5;
    // Backend-ийн `/places/` нь зайгаар эрэмбэлж чаддаггүй (lat/lng-ийг үл
    // тоодог) тул энд үнэлгээгээр эрэмбэлэх сонголт тавив.
    final byRating = filter.ordering == '-rating_avg';

    return Padding(
      padding: const EdgeInsets.only(top: Gap.lg),
      child: SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gap.md),
          children: [
            SelectChip(
              label: 'Одоо нээлттэй',
              selected: filter.openNow,
              leading: StatusDot(color: filter.openNow ? Colors.white : green),
              onTap: () =>
                  notifier.state = filter.copyWith(openNow: !filter.openNow),
            ),
            const SizedBox(width: Gap.sm),
            SelectChip(
              label: '4.5+',
              icon: Icons.star_rounded,
              selected: isTopRated,
              onTap: () => notifier.state = filter.copyWith(
                ratingMin: isTopRated ? null : 4.5,
              ),
            ),
            const SizedBox(width: Gap.sm),
            SelectChip(
              label: 'Болзоонд',
              icon: Icons.local_fire_department_rounded,
              selected: filter.dateSpot,
              onTap: () =>
                  notifier.state = filter.copyWith(dateSpot: !filter.dateSpot),
            ),
            const SizedBox(width: Gap.sm),
            SelectChip(
              label: byRating ? 'Үнэлгээгээр' : 'Шилдгээр',
              icon: Icons.swap_vert_rounded,
              selected: byRating,
              onTap: () => notifier.state = filter.copyWith(
                ordering: byRating ? '-ranking_score' : '-rating_avg',
              ),
            ),
            const SizedBox(width: Gap.sm),
            SelectChip(
              label: 'Шүүлтүүр',
              icon: Icons.tune_rounded,
              selected: false,
              onTap: onOpenSheet,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCount extends StatelessWidget {
  const _ResultCount({required this.state});

  final PlaceListState state;

  @override
  Widget build(BuildContext context) {
    if (state.places.isEmpty) return const SizedBox(height: Gap.md);

    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
      child: Text(
        '${state.total} газар',
        style: theme.textTheme.labelMedium,
      ),
    );
  }
}
