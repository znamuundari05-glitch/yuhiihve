import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/place_providers.dart';

/// Шүүлтүүрийн доод хуудас.
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key});

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late PlaceFilter _draft;

  static const _districts = [
    'Сүхбаатар',
    'Чингэлтэй',
    'Баянзүрх',
    'Хан-Уул',
    'Баянгол',
    'Сонгинохайрхан',
  ];

  static const _orderings = [
    ('-ranking_score', 'Шилдэг нь эхэндээ'),
    ('-rating_avg', 'Үнэлгээгээр'),
    ('-favorite_count', 'Хамгийн их хадгалсан'),
    ('average_check', 'Хямд нь эхэндээ'),
    ('-created_at', 'Шинээр нэмэгдсэн'),
  ];

  @override
  void initState() {
    super.initState();
    _draft = ref.read(placeFilterProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: Row(
                children: [
                  Text(
                    'Шүүх',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () =>
                        setState(() => _draft = const PlaceFilter()),
                    child: const Text('Цэвэрлэх'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.all(Gap.md),
                children: [
                  _Label('Ангилал'),
                  categories.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, __) => const Text('Ангилал ачаалж чадсангүй'),
                    data: (items) => Wrap(
                      spacing: Gap.sm,
                      children: [
                        for (final category in items)
                          FilterChip(
                            label: Text(category.name),
                            selected: _draft.category == category.slug,
                            onSelected: (selected) => setState(() {
                              _draft = _draft.copyWith(
                                category: selected ? category.slug : null,
                              );
                            }),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: Gap.lg),
                  _Label('Дүүрэг'),
                  Wrap(
                    spacing: Gap.sm,
                    children: [
                      for (final district in _districts)
                        FilterChip(
                          label: Text(district),
                          selected: _draft.district == district,
                          onSelected: (selected) => setState(() {
                            _draft = _draft.copyWith(
                              district: selected ? district : null,
                            );
                          }),
                        ),
                    ],
                  ),

                  const SizedBox(height: Gap.lg),
                  _Label('Үнийн түвшин'),
                  Wrap(
                    spacing: Gap.sm,
                    children: [
                      for (var level = 1; level <= 4; level++)
                        FilterChip(
                          label: Text('₮' * level),
                          selected: _draft.priceMax == level,
                          onSelected: (selected) => setState(() {
                            _draft = _draft.copyWith(
                              priceMax: selected ? level : null,
                            );
                          }),
                        ),
                    ],
                  ),

                  const SizedBox(height: Gap.lg),
                  _Label('Хамгийн бага үнэлгээ'),
                  Wrap(
                    spacing: Gap.sm,
                    children: [
                      for (final rating in [3.0, 3.5, 4.0, 4.5])
                        FilterChip(
                          avatar: const Icon(
                            Icons.star,
                            size: 16,
                            color: AppTheme.star,
                          ),
                          label: Text('$rating+'),
                          selected: _draft.ratingMin == rating,
                          onSelected: (selected) => setState(() {
                            _draft = _draft.copyWith(
                              ratingMin: selected ? rating : null,
                            );
                          }),
                        ),
                    ],
                  ),

                  const SizedBox(height: Gap.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Яг одоо нээлттэй'),
                    value: _draft.openNow,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(openNow: value),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Болзоонд тохиромжтой'),
                    subtitle: const Text(
                      'Романтик орчин, тусгаарлагдсан ширээ',
                    ),
                    value: _draft.dateSpot,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(dateSpot: value),
                    ),
                  ),

                  const SizedBox(height: Gap.lg),
                  _Label('Эрэмбэлэх'),
                  RadioGroup<String>(
                    groupValue: _draft.ordering,
                    onChanged: (selected) => setState(
                      () => _draft = _draft.copyWith(ordering: selected),
                    ),
                    child: Column(
                      children: [
                        for (final (value, label) in _orderings)
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            title: Text(label),
                            value: value,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: FilledButton(
                  onPressed: () {
                    ref.read(placeFilterProvider.notifier).state = _draft;
                    Navigator.of(context).pop();
                  },
                  child: const Text('Хэрэглэх'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
