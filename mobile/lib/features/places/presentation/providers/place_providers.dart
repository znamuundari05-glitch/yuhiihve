import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../../data/models/place.dart';
import '../../data/sources/place_repository.dart';

final placeRepositoryProvider = Provider<PlaceRepository>((ref) {
  return PlaceRepository(ref.watch(apiClientProvider));
});

/// Нүүр хуудасны ангилалууд.
final categoriesProvider = FutureProvider<List<Category>>((ref) {
  return ref.watch(placeRepositoryProvider).categories();
});

/// Онцлох газрууд.
final featuredPlacesProvider = FutureProvider<List<Place>>((ref) {
  return ref.watch(placeRepositoryProvider).featured();
});

/// Trending — сүүлийн 7 хоног.
final trendingPlacesProvider = FutureProvider<List<Place>>((ref) {
  return ref.watch(placeRepositoryProvider).trending();
});

/// Шилдэг жагсаалт. Ангиллаар нарийсгаж болно.
final topPlacesProvider = FutureProvider.family<List<Place>, String?>((
  ref,
  category,
) {
  return ref.watch(placeRepositoryProvider).top(category: category);
});

/// Нэг газрын дэлгэрэнгүй.
final placeDetailProvider = FutureProvider.family<PlaceDetail, String>((
  ref,
  slug,
) {
  return ref.watch(placeRepositoryProvider).detail(slug);
});

/// Жагсаалтын шүүлтүүрийн төлөв.
class PlaceFilter {
  const PlaceFilter({
    this.category,
    this.cuisine,
    this.district,
    this.priceMin,
    this.priceMax,
    this.ratingMin,
    this.openNow = false,
    this.dateSpot = false,
    this.ordering = '-ranking_score',
  });

  final String? category;
  final String? cuisine;
  final String? district;
  final int? priceMin;
  final int? priceMax;
  final double? ratingMin;
  final bool openNow;
  final bool dateSpot;
  final String ordering;

  bool get isEmpty =>
      category == null &&
      cuisine == null &&
      district == null &&
      priceMin == null &&
      priceMax == null &&
      ratingMin == null &&
      !openNow &&
      !dateSpot;

  PlaceFilter copyWith({
    Object? category = _unset,
    Object? cuisine = _unset,
    Object? district = _unset,
    Object? priceMin = _unset,
    Object? priceMax = _unset,
    Object? ratingMin = _unset,
    bool? openNow,
    bool? dateSpot,
    String? ordering,
  }) {
    return PlaceFilter(
      category: category == _unset ? this.category : category as String?,
      cuisine: cuisine == _unset ? this.cuisine : cuisine as String?,
      district: district == _unset ? this.district : district as String?,
      priceMin: priceMin == _unset ? this.priceMin : priceMin as int?,
      priceMax: priceMax == _unset ? this.priceMax : priceMax as int?,
      ratingMin: ratingMin == _unset ? this.ratingMin : ratingMin as double?,
      openNow: openNow ?? this.openNow,
      dateSpot: dateSpot ?? this.dateSpot,
      ordering: ordering ?? this.ordering,
    );
  }

  static const _unset = Object();

  @override
  bool operator ==(Object other) =>
      other is PlaceFilter &&
      other.category == category &&
      other.cuisine == cuisine &&
      other.district == district &&
      other.priceMin == priceMin &&
      other.priceMax == priceMax &&
      other.ratingMin == ratingMin &&
      other.openNow == openNow &&
      other.dateSpot == dateSpot &&
      other.ordering == ordering;

  @override
  int get hashCode => Object.hash(
    category,
    cuisine,
    district,
    priceMin,
    priceMax,
    ratingMin,
    openNow,
    dateSpot,
    ordering,
  );
}

final placeFilterProvider = StateProvider<PlaceFilter>(
  (ref) => const PlaceFilter(),
);

/// Хуудаслалттай жагсаалт — гүйлгэх бүрт дараагийн хуудсыг нэмнэ.
class PlaceListState {
  const PlaceListState({
    this.places = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.page = 1,
    this.total = 0,
  });

  final List<Place> places;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final int page;

  /// Шүүлтүүрт тохирох нийт газрын тоо (зөвхөн эхний хуудаснаас).
  final int total;

  PlaceListState copyWith({
    List<Place>? places,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    int? page,
    int? total,
  }) {
    return PlaceListState(
      places: places ?? this.places,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: error,
      page: page ?? this.page,
      total: total ?? this.total,
    );
  }
}

class PlaceListNotifier extends StateNotifier<PlaceListState> {
  PlaceListNotifier(this._repository, this._filter)
    : super(const PlaceListState()) {
    refresh();
  }

  final PlaceRepository _repository;
  final PlaceFilter _filter;

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _fetch(1);
      state = PlaceListState(
        places: result.results,
        hasMore: result.hasMore,
        page: 1,
        total: result.count,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final next = state.page + 1;
      final result = await _fetch(next);
      state = state.copyWith(
        places: [...state.places, ...result.results],
        isLoadingMore: false,
        hasMore: result.hasMore,
        page: next,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  /// Хадгалах товч дарахад жагсаалтын мөрийг шууд шинэчилнэ (optimistic).
  Future<void> toggleFavorite(String slug) async {
    final index = state.places.indexWhere((p) => p.slug == slug);
    if (index == -1) return;

    final original = state.places[index];
    final optimistic = original.copyWith(
      isFavorited: !original.isFavorited,
      favoriteCount: original.favoriteCount + (original.isFavorited ? -1 : 1),
    );
    state = state.copyWith(places: [...state.places]..[index] = optimistic);

    try {
      final result = await _repository.toggleFavorite(slug);
      state = state.copyWith(
        places: [...state.places]
          ..[index] = original.copyWith(
            isFavorited: result.favorited,
            favoriteCount: result.count,
          ),
      );
    } catch (_) {
      // Алдаа гарвал хуучин төлөв рүү буцаана
      state = state.copyWith(places: [...state.places]..[index] = original);
      rethrow;
    }
  }

  Future<Paged<Place>> _fetch(int page) {
    return _repository.list(
      page: page,
      category: _filter.category,
      cuisine: _filter.cuisine,
      district: _filter.district,
      priceMin: _filter.priceMin,
      priceMax: _filter.priceMax,
      ratingMin: _filter.ratingMin,
      openNow: _filter.openNow,
      dateSpot: _filter.dateSpot,
      ordering: _filter.ordering,
    );
  }
}

final placeListProvider =
    StateNotifierProvider<PlaceListNotifier, PlaceListState>((ref) {
      return PlaceListNotifier(
        ref.watch(placeRepositoryProvider),
        ref.watch(placeFilterProvider),
      );
    });
