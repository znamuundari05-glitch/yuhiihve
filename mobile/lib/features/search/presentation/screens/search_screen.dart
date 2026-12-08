import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/providers/place_providers.dart';
import '../../../places/presentation/widgets/place_card.dart';

/// Хайлтын дэлгэц — дээр нь том хайлтын мөр, доор нь нарийн мөр бүхий үр дүн.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;

  List<Place> _results = [];
  bool _loading = false;
  String? _error;
  bool _searched = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Бичих бүрт биш, 350мс чимээгүй болсны дараа хайна.
  void _onChanged(String value) {
    _debounce?.cancel();
    setState(() {}); // цэвэрлэх товчийг шинэчлэхэд
    if (value.trim().length < 2) {
      setState(() {
        _results = [];
        _searched = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final paged = await ref
          .read(placeRepositoryProvider)
          .search(query.trim());
      if (!mounted) return;
      setState(() {
        _results = paged.results;
        _loading = false;
        _searched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Хайлт амжилтгүй боллоо.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.sm, Gap.md, Gap.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(Routes.home),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Буцах',
                      ),
                      Expanded(
                        child: Text('Хайх', style: theme.textTheme.titleLarge),
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.sm),
                  Padding(
                    padding: const EdgeInsets.only(left: Gap.sm),
                    child: SearchPillBar(
                      hint: 'Ресторан, кафе, хоолны төрөл…',
                      controller: _controller,
                      onChanged: _onChanged,
                      autofocus: true,
                      onClear: _controller.text.isEmpty
                          ? null
                          : () {
                              _controller.clear();
                              _onChanged('');
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const ListSkeleton(count: 3);

    if (_error != null) {
      return ErrorView(message: _error!, onRetry: () => _search(_controller.text));
    }

    if (!_searched) {
      return const EmptyView(
        icon: Icons.search,
        message: 'Хайх үгээ бичнэ үү.\nЖишээ: "кофе", "шарсан мах", "Сүхбаатар"',
      );
    }

    if (_results.isEmpty) {
      return const EmptyView(
        message: 'Тохирох газар олдсонгүй.\nӨөр үгээр оролдож үзнэ үү.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.xl),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final place = _results[index];
        return PlaceRow(
          place: place,
          onTap: () => context.push(Routes.place(place.slug)),
          trailing: _Distance(place: place),
        );
      },
    );
  }
}

/// Мөрийн баруун талын зай ба нээлттэй эсэх.
class _Distance extends StatelessWidget {
  const _Distance({required this.place});

  final Place place;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (place.distanceKm != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.near_me_rounded,
                size: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 3),
              Text(place.distanceLabel, style: theme.textTheme.labelSmall),
            ],
          )
        else
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 14, color: AppTheme.star),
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
        const SizedBox(height: 5),
        Text(
          place.isOpenNow ? 'Одоо нээлттэй' : 'Хаалттай',
          style: theme.textTheme.labelSmall?.copyWith(
            color: place.isOpenNow
                ? AppTheme.open(context)
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
