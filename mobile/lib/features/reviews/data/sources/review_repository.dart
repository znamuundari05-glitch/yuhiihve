import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';
import '../models/review.dart';

class ReviewRepository {
  const ReviewRepository(this._client);

  final ApiClient _client;

  Future<List<Review>> forPlace(String slug, {int page = 1}) async {
    final data = await _client.get<Map<String, dynamic>>(
      ApiConfig.reviews,
      query: {'place': slug, 'page': page},
    );
    return (data['results'] as List)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Review>> mine() async {
    final data = await _client.get<Map<String, dynamic>>(ApiConfig.myReviews);
    return (data['results'] as List)
        .map((e) => Review.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Review> create({
    required String placeSlug,
    required int rating,
    String? title,
    String? body,
    int? ratingFood,
    int? ratingService,
    int? ratingAmbience,
    int? ratingValue,
    DateTime? visitedAt,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiConfig.reviews,
      data: {
        'place': placeSlug,
        'rating': rating,
        if (title != null && title.isNotEmpty) 'title': title,
        if (body != null && body.isNotEmpty) 'body': body,
        if (ratingFood != null) 'rating_food': ratingFood,
        if (ratingService != null) 'rating_service': ratingService,
        if (ratingAmbience != null) 'rating_ambience': ratingAmbience,
        if (ratingValue != null) 'rating_value': ratingValue,
        if (visitedAt != null)
          'visited_at': visitedAt.toIso8601String().split('T').first,
      },
    );
    return Review.fromJson(data);
  }

  Future<void> delete(String uuid) =>
      _client.delete('${ApiConfig.reviews}$uuid/');

  /// "Хэрэгтэй" санал өгөх / буцаах. Буцаах утга: шинэ тоо.
  Future<int> toggleHelpful(String uuid, {required bool currentlyVoted}) async {
    final path = ApiConfig.reviewHelpful(uuid);
    if (currentlyVoted) {
      final data = await _client.dio.delete<Map<String, dynamic>>(path);
      return data.data?['helpful_count'] as int? ?? 0;
    }
    final data = await _client.post<Map<String, dynamic>>(path);
    return data['helpful_count'] as int? ?? 0;
  }

  Future<void> report(String uuid, {required String reason, String? note}) {
    return _client.post(
      ApiConfig.reviewReport(uuid),
      data: {'reason': reason, if (note != null) 'note': note},
    );
  }
}
