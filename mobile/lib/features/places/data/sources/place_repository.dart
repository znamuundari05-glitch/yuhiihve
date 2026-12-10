import 'package:dio/dio.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';
import '../models/picked_photo.dart';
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

  /// Газрын зураг дээр тавих БҮХ газар.
  ///
  /// `/nearby/` нь радиусаар хязгаарладаг тул энд жирийн жагсаалтыг
  /// хуудас дараалан уншина. `maxPages` нь хамгаалалт: газрын тоо олширвол
  /// зураг дээр хэдэн мянган тэмдэг тавихгүй.
  Future<({List<Place> places, bool truncated})> allForMap({
    String? category,
    int maxPages = 5,
    int pageSize = 100,
  }) async {
    final all = <Place>[];
    var page = 1;
    var hasMore = true;

    while (hasMore && page <= maxPages) {
      final data = await _client.get<Map<String, dynamic>>(
        ApiConfig.places,
        query: {
          'page': page,
          'page_size': pageSize,
          'ordering': '-ranking_score',
          if (category != null) 'category': category,
        },
      );
      final paged = _toPaged(data);
      all.addAll(paged.results);
      hasMore = paged.hasMore;
      page++;
    }

    return (places: all, truncated: hasMore);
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

  /// Шинэ газар нэмнэ.
  ///
  /// Backend дээр газар шууд `published` төлөвтэй үүсэж, рэнкийн оноо нь
  /// тэр дор нь бодогддог. Иймд буцаад жагсаалтаас шууд харагдана.
  Future<void> submitPlace({
    required String name,
    required int categoryId,
    required String address,
    required double latitude,
    required double longitude,
    String? district,
    String? shortDescription,
    String? description,
    String? phone,
    String? website,
    int? priceLevel,
    List<PickedPhoto> photos = const [],
  }) async {
    String? trimmed(String? value) {
      final text = value?.trim();
      return (text == null || text.isEmpty) ? null : text;
    }

    final fields = <String, dynamic>{
      'name': name.trim(),
      'category': categoryId,
      'address': address.trim(),
      // Backend нь DecimalField(decimal_places=6) — 6 орноор илгээнэ.
      'latitude': latitude.toStringAsFixed(6),
      'longitude': longitude.toStringAsFixed(6),
      if (trimmed(district) != null) 'district': trimmed(district),
      if (trimmed(shortDescription) != null)
        'short_description': trimmed(shortDescription),
      if (trimmed(description) != null) 'description': trimmed(description),
      if (trimmed(phone) != null) 'phone': trimmed(phone),
      if (trimmed(website) != null) 'website': trimmed(website),
      if (priceLevel != null) 'price_level': priceLevel,
    };

    await _client.post<Map<String, dynamic>>(
      ApiConfig.places,
      data: _body(fields, photos),
    );
  }

  /// Газрын мэдээллийг засна.
  ///
  /// Зөвхөн дамжуулсан талбарууд өөрчлөгдөнө (PATCH). Нэмсэн зураг нь
  /// байгаа зургуудын ард залгагдана — өмнөх нүүр зураг хэвээр үлдэнэ.
  Future<void> updatePlace({
    required String slug,
    String? name,
    int? categoryId,
    String? address,
    double? latitude,
    double? longitude,
    String? district,
    String? shortDescription,
    String? description,
    String? phone,
    String? website,
    int? priceLevel,
    List<PickedPhoto> photos = const [],
  }) async {
    final fields = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (categoryId != null) 'category': categoryId,
      if (address != null) 'address': address.trim(),
      if (latitude != null) 'latitude': latitude.toStringAsFixed(6),
      if (longitude != null) 'longitude': longitude.toStringAsFixed(6),
      if (district != null) 'district': district,
      if (shortDescription != null) 'short_description': shortDescription.trim(),
      if (description != null) 'description': description.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (website != null) 'website': website.trim(),
      if (priceLevel != null) 'price_level': priceLevel,
    };

    await _client.patch<Map<String, dynamic>>(
      ApiConfig.placeDetail(slug),
      data: _body(fields, photos),
    );
  }

  /// Газрыг устгана (backend дээр зөөлөн устгалт — сэргээж болно).
  Future<void> deletePlace(String slug) async {
    await _client.delete(ApiConfig.placeDetail(slug));
  }

  /// Зураггүй бол энгийн JSON, зурагтай бол multipart бие буцаана.
  ///
  /// Backend `photos` түлхүүрийг давтсанаар жагсаалт болгон уншина
  /// (DRF `ListField`), эхний зураг нь нүүр зураг болно.
  Object _body(Map<String, dynamic> fields, List<PickedPhoto> photos) {
    if (photos.isEmpty) return fields;

    final form = FormData.fromMap(
      fields.map((key, value) => MapEntry(key, '$value')),
    );
    for (final photo in photos) {
      form.files.add(
        MapEntry(
          'photos',
          MultipartFile.fromBytes(photo.bytes, filename: photo.name),
        ),
      );
    }
    return form;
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
