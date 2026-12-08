import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../providers/place_providers.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/place_card.dart';

/// Газруудын бүрэн жагсаалт — шүүлтүүр ба тасралтгүй гүйлгэлттэй.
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
    final filter = ref.watch(placeFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Газрууд'),
        actions: [
          IconButton(
            onPressed: () => context.push(Routes.search),
            icon: const Icon(Icons.search),
          ),
          Badge(
            isLabelVisible: !filter.isEmpty,
            child: IconButton(
              onPressed: _openFilters,
              icon: const Icon(Icons.tune),
              tooltip: 'Шүүх',
            ),
          ),
          const SizedBox(width: Gap.sm),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (state.isLoading && state.places.isEmpty) {
            return const ListSkeleton(count: 4);
          }
          if (state.error != null && state.places.isEmpty) {
            return ErrorView(
              message: 'Жагсаалт ачаалж чадсангүй.',
              onRetry: () => ref.read(placeListProvider.notifier).refresh(),
            );
          }
          if (state.places.isEmpty) {
            return EmptyView(
              message: 'Шүүлтүүрт тохирох газар олдсонгүй.',
              action: filter.isEmpty
                  ? null
                  : OutlinedButton(
                      onPressed: () =>
                          ref.read(placeFilterProvider.notifier).state =
                              const PlaceFilter(),
                      child: const Text('Шүүлтүүр цэвэрлэх'),
                    ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(placeListProvider.notifier).refresh(),
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(Gap.md),
              itemCount: state.places.length + (state.isLoadingMore ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: Gap.md),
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
                  onTap: () => context.push(Routes.place(place.slug)),
                  onFavoriteTap: () => _toggleFavorite(place.slug),
                );
              },
            ),
          );
        },
      ),
    );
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
