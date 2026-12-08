class Review {
  const Review({
    required this.uuid,
    required this.rating,
    required this.authorName,
    this.authorAvatar,
    this.authorVerified = false,
    this.title = '',
    this.body = '',
    this.photos = const [],
    this.helpfulCount = 0,
    this.votedHelpful = false,
    this.isMine = false,
    this.placeName = '',
    this.placeSlug = '',
    this.ratingFood,
    this.ratingService,
    this.ratingAmbience,
    this.ratingValue,
    this.visitedAt,
    required this.createdAt,
  });

  final String uuid;
  final int rating;
  final String authorName;
  final String? authorAvatar;
  final bool authorVerified;
  final String title;
  final String body;
  final List<String> photos;
  final int helpfulCount;
  final bool votedHelpful;
  final bool isMine;
  final String placeName;
  final String placeSlug;
  final int? ratingFood;
  final int? ratingService;
  final int? ratingAmbience;
  final int? ratingValue;
  final DateTime? visitedAt;
  final DateTime createdAt;

  /// "3 хоногийн өмнө" хэлбэрээр.
  String get relativeTime {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inDays > 365) return '${diff.inDays ~/ 365} жилийн өмнө';
    if (diff.inDays > 30) return '${diff.inDays ~/ 30} сарын өмнө';
    if (diff.inDays > 0) return '${diff.inDays} хоногийн өмнө';
    if (diff.inHours > 0) return '${diff.inHours} цагийн өмнө';
    if (diff.inMinutes > 0) return '${diff.inMinutes} минутын өмнө';
    return 'дөнгөж сая';
  }

  factory Review.fromJson(Map<String, dynamic> json) {
    final author = json['author'] as Map<String, dynamic>?;
    return Review(
      uuid: json['uuid'] as String,
      rating: json['rating'] as int? ?? 0,
      authorName: author?['display_name'] as String? ?? 'Хэрэглэгч',
      authorAvatar: author?['avatar'] as String?,
      authorVerified: author?['is_verified'] as bool? ?? false,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      photos:
          (json['photos'] as List?)
              ?.map((e) => (e as Map<String, dynamic>)['image'].toString())
              .toList() ??
          const [],
      helpfulCount: json['helpful_count'] as int? ?? 0,
      votedHelpful: json['voted_helpful'] as bool? ?? false,
      isMine: json['is_mine'] as bool? ?? false,
      placeName: json['place_name'] as String? ?? '',
      placeSlug: json['place_slug'] as String? ?? '',
      ratingFood: json['rating_food'] as int?,
      ratingService: json['rating_service'] as int?,
      ratingAmbience: json['rating_ambience'] as int?,
      ratingValue: json['rating_value'] as int?,
      visitedAt: json['visited_at'] != null
          ? DateTime.tryParse(json['visited_at'] as String)
          : null,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
