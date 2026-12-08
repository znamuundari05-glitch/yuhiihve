import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../../data/models/review.dart';
import '../../data/sources/review_repository.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(apiClientProvider));
});

/// Тухайн газрын үнэлгээнүүд.
final placeReviewsProvider = FutureProvider.family<List<Review>, String>((
  ref,
  slug,
) {
  return ref.watch(reviewRepositoryProvider).forPlace(slug);
});

/// Миний бичсэн үнэлгээнүүд.
final myReviewsProvider = FutureProvider<List<Review>>((ref) {
  return ref.watch(reviewRepositoryProvider).mine();
});
