/// Газрын жагсаалтад харагдах загвар (backend-ийн PlaceListSerializer).
class Place {
  const Place({
    required this.uuid,
    required this.name,
    required this.slug,
    required this.category,
    required this.district,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.priceLevel,
    required this.ratingAvg,
    required this.ratingCount,
    this.shortDescription = '',
    this.categorySlug = '',
    this.cuisines = const [],
    this.averageCheck,
    this.rankingScore = 0,
    this.favoriteCount = 0,
    this.isFeatured = false,
    this.isVerified = false,
    this.coverImage,
    this.distanceKm,
    this.isFavorited = false,
    this.isOpenNow = false,
    this.canEdit = false,
    this.rank,
  });

  final String uuid;
  final String name;
  final String slug;
  final String shortDescription;
  final String category;
  final String categorySlug;
  final List<String> cuisines;
  final String district;
  final String address;
  final double latitude;
  final double longitude;
  final int priceLevel;
  final int? averageCheck;
  final double ratingAvg;
  final int ratingCount;
  final double rankingScore;
  final int favoriteCount;
  final bool isFeatured;
  final bool isVerified;
  final String? coverImage;
  final double? distanceKm;
  final bool isFavorited;

  /// Яг одоо нээлттэй эсэх (backend нэг дэд асуулгаар бодно).
  final bool isOpenNow;

  /// Энэ хэрэглэгч тус газрыг засах, устгах эрхтэй эсэх.
  ///
  /// Backend-ээс ирнэ — өөрийн нэмсэн газар, эсвэл админ бол үнэн. Товч
  /// харуулах эсэхийг л шийднэ; жинхэнэ эрхийг backend шалгана.
  final bool canEdit;

  /// Рэнкийн жагсаалтад backend нэмж өгдөг байрлалын дугаар.
  final int? rank;

  /// "₮₮₮" хэлбэрээр.
  String get priceLabel => '₮' * priceLevel.clamp(1, 4);

  /// "4.6" — үнэлгээгүй бол "Шинэ".
  String get ratingLabel =>
      ratingCount == 0 ? 'Шинэ' : ratingAvg.toStringAsFixed(1);

  String get distanceLabel {
    final d = distanceKm;
    if (d == null) return '';
    return d < 1 ? '${(d * 1000).round()} м' : '${d.toStringAsFixed(1)} км';
  }

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      uuid: json['uuid'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      shortDescription: json['short_description'] as String? ?? '',
      category: json['category']?.toString() ?? '',
      categorySlug: json['category_slug'] as String? ?? '',
      cuisines:
          (json['cuisines'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      district: json['district'] as String? ?? '',
      address: json['address'] as String? ?? '',
      latitude: _toDouble(json['latitude']) ?? 0,
      longitude: _toDouble(json['longitude']) ?? 0,
      priceLevel: json['price_level'] as int? ?? 2,
      averageCheck: json['average_check'] as int?,
      ratingAvg: _toDouble(json['rating_avg']) ?? 0,
      ratingCount: json['rating_count'] as int? ?? 0,
      rankingScore: _toDouble(json['ranking_score']) ?? 0,
      favoriteCount: json['favorite_count'] as int? ?? 0,
      isFeatured: json['is_featured'] as bool? ?? false,
      isVerified: json['is_verified'] as bool? ?? false,
      coverImage: json['cover_image'] as String?,
      distanceKm: _toDouble(json['distance_km']),
      isFavorited: json['is_favorited'] as bool? ?? false,
      isOpenNow: json['is_open_now'] as bool? ?? false,
      canEdit: json['can_edit'] as bool? ?? false,
      rank: json['rank'] as int?,
    );
  }

  Place copyWith({bool? isFavorited, int? favoriteCount}) {
    return Place(
      uuid: uuid,
      name: name,
      slug: slug,
      shortDescription: shortDescription,
      category: category,
      categorySlug: categorySlug,
      cuisines: cuisines,
      district: district,
      address: address,
      latitude: latitude,
      longitude: longitude,
      priceLevel: priceLevel,
      averageCheck: averageCheck,
      ratingAvg: ratingAvg,
      ratingCount: ratingCount,
      rankingScore: rankingScore,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      isFeatured: isFeatured,
      isVerified: isVerified,
      coverImage: coverImage,
      distanceKm: distanceKm,
      isFavorited: isFavorited ?? this.isFavorited,
      isOpenNow: isOpenNow,
      canEdit: canEdit,
      rank: rank,
    );
  }
}

/// Дэлгэрэнгүй дэлгэцийн нэмэлт мэдээлэл.
class PlaceDetail {
  const PlaceDetail({
    required this.place,
    this.description = '',
    this.nameEn = '',
    this.phone = '',
    this.website = '',
    this.facebook = '',
    this.instagram = '',
    this.amenities = const [],
    this.photos = const [],
    this.openingHours = const [],
    this.acceptsReservation = false,
    this.hasDelivery = false,
    this.isOpenNow = false,
    this.capacity,
    this.viewCount = 0,
    this.categoryId,
  });

  final Place place;
  final String description;
  final String nameEn;
  final String phone;
  final String website;
  final String facebook;
  final String instagram;
  final List<String> amenities;
  final List<String> photos;
  final List<OpeningHour> openingHours;
  final bool acceptsReservation;
  final bool hasDelivery;
  final bool isOpenNow;
  final int? capacity;
  final int viewCount;

  /// Ангиллын дугаар. Жагсаалтын хариунд ангилал зөвхөн нэрээр ирдэг тул
  /// энэ нь дэлгэрэнгүй хариунд л утгатай — засварлах маягтад хэрэгтэй.
  final int? categoryId;

  factory PlaceDetail.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    return PlaceDetail(
      place: Place.fromJson(json),
      description: json['description'] as String? ?? '',
      nameEn: json['name_en'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      website: json['website'] as String? ?? '',
      facebook: json['facebook'] as String? ?? '',
      instagram: json['instagram'] as String? ?? '',
      amenities:
          (json['amenities'] as List?)
              ?.map((e) => (e as Map<String, dynamic>)['name'].toString())
              .toList() ??
          const [],
      photos:
          (json['photos'] as List?)
              ?.map((e) => (e as Map<String, dynamic>)['image'].toString())
              .toList() ??
          const [],
      openingHours:
          (json['opening_hours'] as List?)
              ?.map((e) => OpeningHour.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      acceptsReservation: json['accepts_reservation'] as bool? ?? false,
      hasDelivery: json['has_delivery'] as bool? ?? false,
      isOpenNow: json['is_open_now'] as bool? ?? false,
      capacity: json['capacity'] as int?,
      viewCount: json['view_count'] as int? ?? 0,
      categoryId: category is Map<String, dynamic> ? category['id'] as int? : null,
    );
  }
}

class OpeningHour {
  const OpeningHour({
    required this.weekday,
    required this.weekdayName,
    required this.isClosed,
    this.opensAt,
    this.closesAt,
  });

  final int weekday;
  final String weekdayName;
  final bool isClosed;
  final String? opensAt;
  final String? closesAt;

  String get label {
    if (isClosed) return 'Амарна';
    if (opensAt == null || closesAt == null) return '—';
    return '${_short(opensAt!)} – ${_short(closesAt!)}';
  }

  static String _short(String time) =>
      time.length >= 5 ? time.substring(0, 5) : time;

  factory OpeningHour.fromJson(Map<String, dynamic> json) {
    return OpeningHour(
      weekday: json['weekday'] as int,
      weekdayName: json['weekday_display'] as String? ?? '',
      isClosed: json['is_closed'] as bool? ?? false,
      opensAt: json['opens_at'] as String?,
      closesAt: json['closes_at'] as String?,
    );
  }
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.slug,
    this.icon = '',
    this.placeCount = 0,
  });

  final int id;
  final String name;
  final String slug;
  final String icon;
  final int placeCount;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as int,
    name: json['name'] as String,
    slug: json['slug'] as String,
    icon: json['icon'] as String? ?? '',
    placeCount: json['place_count'] as int? ?? 0,
  );
}

double? _toDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
