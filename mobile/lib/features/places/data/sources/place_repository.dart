import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';
import '../models/place.dart';

/// Нэг хуудас үр дүн — pagination-тай хариуг багцална.
class Paged<T> {
  const Paged({required this.results, required this.count, this.next});

  final List<T> results;
  final int count;
  final String? next;

  bool get hasMore => next != null;
}

/// Газартай холбоотой бүх API дуудлага энд төвлөрнө.
class PlaceRepository {
  const PlaceRepository(this._client);

  final ApiClient _client;

  Future<Paged<Place>> list({
    int page = 1,
    String? category,
    String? cuisine,
    String? district,
    int? priceMin,
    int? priceMax,
    double? ratingMin,
    bool? openNow,
    bool? dateSpot,
    String ordering = '-ranking_score',
    double? lat,
    double? lng,
    double? radiusKm,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'ordering': ordering,
      if (category != null) 'category': category,
      if (cuisine != null) 'cuisine': cuisine,
      if (district != null) 'district': district,
      if (priceMin != null) 'price_min': priceMin,
      if (priceMax != null) 'price_max': priceMax,
      if (ratingMin != null) 'rating_min': ratingMin,
      if (openNow == true) 'open_now': true,
      if (dateSpot == true) 'date_spot': true,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (radiusKm != null) 'radius_km': radiusKm,
    };

    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.places,
      query: query,
    );
    return _toPaged(data);
  }

  Future<PlaceDetail> detail(String slug) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.placeDetail(slug),
    );
    return PlaceDetail.fromJson(data);
  }

  Future<Paged<Place>> nearby({
    required double lat,
    required double lng,
    double radiusKm = 3,
    int page = 1,
  }) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.nearbyPlaces,
      query: {'lat': lat, 'lng': lng, 'radius_km': radiusKm, 'page': page},
    );
    return _toPaged(data);
  }

  Future<List<Place>> featured() async {
    final data = await _client.get<List<dynamic>>(ApiConfig.featuredPlaces);
    return data.map((e) => Place.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Category>> categories() async {
    final data = await _client.get<List<dynamic>>(ApiConfig.categories);
    return data
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Place>> top({String? category, int limit = 20}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.topPlaces,
      query: {'limit': limit, if (category != null) 'category': category},
    );
    return (data['results'] as List)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Place>> trending({int days = 7, int limit = 20}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.trending,
      query: {'days': days, 'limit': limit},
    );
    return (data['results'] as List)
        .map((e) => Place.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Paged<Place>> search(String query, {int page = 1}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.search,
      query: {'q': query, 'page': page},
    );
    return _toPaged(data);
  }

  /// Хадгалах/хасах. Буцаах утга: шинэ төлөв ба нийт тоо.
  Future<({bool favorited, int count})> toggleFavorite(String slug) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiConfig.toggleFavorite(slug),
    );
    return (
      favorited: data['favorited'] as bool,
      count: data['favorite_count'] as int,
    );
  }

  Paged<Place> _toPaged(Map<String, dynamic> data) {
    return Paged(
      results: (data['results'] as List)
          .map((e) => Place.fromJson(e as Map<String, dynamic>))
          .toList(),
      count: data['count'] as int? ?? 0,
      next: data['next'] as String?,
    );
  }
}
