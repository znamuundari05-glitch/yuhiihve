import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../places/data/models/place.dart';
import '../../../places/presentation/providers/place_providers.dart';
import '../../../places/presentation/widgets/place_card.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: _search,
          decoration: InputDecoration(
            hintText: 'Ресторан, кафе, хоолны төрөл…',
            border: InputBorder.none,
            filled: false,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      _onChanged('');
                    },
                  ),
          ),
        ),
      ),
      body: Builder(
        builder: (context) {
          if (_loading) {
            return const ListSkeleton(count: 3);
          }
          if (_error != null) {
            return ErrorView(
              message: _error!,
              onRetry: () => _search(_controller.text),
            );
          }
          if (!_searched) {
            return const EmptyView(
              icon: Icons.search,
              message:
                  'Хайх үгээ бичнэ үү.\nЖишээ: "кофе", "шарсан мах", "Сүхбаатар"',
            );
          }
          if (_results.isEmpty) {
            return const EmptyView(
              message: 'Тохирох газар олдсонгүй.\nӨөр үгээр оролдож үзнэ үү.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(Gap.md),
            itemCount: _results.length,
            separatorBuilder: (_, __) => const SizedBox(height: Gap.md),
            itemBuilder: (context, index) {
              final place = _results[index];
              return PlaceCard(
                place: place,
                onTap: () => context.push(Routes.place(place.slug)),
              );
            },
          );
        },
      ),
    );
  }
}
