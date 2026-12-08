import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../places/presentation/providers/place_providers.dart';
import '../../../places/presentation/widgets/place_card.dart';

/// Шилдэг газруудын жагсаалт — ангилал бүрээр таб.
class RankingScreen extends ConsumerStatefulWidget {
  const RankingScreen({super.key});

  @override
  ConsumerState<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends ConsumerState<RankingScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final places = ref.watch(topPlacesProvider(_category));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Шилдэг газрууд'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: SizedBox(
            height: 56,
            child: categories.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (items) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.sm),
                    child: ChoiceChip(
                      label: const Text('Бүгд'),
                      selected: _category == null,
                      onSelected: (_) => setState(() => _category = null),
                    ),
                  ),
                  for (final category in items)
                    Padding(
                      padding: const EdgeInsets.only(right: Gap.sm),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: _category == category.slug,
                        onSelected: (_) =>
                            setState(() => _category = category.slug),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: places.when(
        loading: () => const ListSkeleton(count: 4),
        error: (e, _) => ErrorView(
          message: 'Жагсаалт ачаалж чадсангүй.',
          onRetry: () => ref.invalidate(topPlacesProvider(_category)),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const EmptyView(
              icon: Icons.leaderboard_outlined,
              message: 'Энэ ангилалд газар алга байна.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(topPlacesProvider(_category)),
            child: ListView.separated(
              padding: const EdgeInsets.all(Gap.md),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: Gap.md),
              itemBuilder: (context, index) {
                if (index == 0) return _RankingExplainer();
                final place = items[index - 1];
                return PlaceCard(
                  place: place,
                  showRank: true,
                  onTap: () => context.push(Routes.place(place.slug)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Рэнк хэрхэн тогтдогийг тайлбарлах тэмдэглэл — хэрэглэгчийн итгэлд чухал.
class _RankingExplainer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Text(
              'Байр нь үнэлгээний чанар, тоо хэмжээ, сүүлийн үеийн '
              'идэвхийг нийлүүлж тооцогддог. Цөөн үнэлгээтэй газар '
              'дээш харайхгүй.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
