class AppUser {
  const AppUser({
    required this.uuid,
    required this.email,
    required this.displayName,
    this.phone = '',
    this.avatar,
    this.bio = '',
    this.isVerified = false,
    this.isBusiness = false,
    this.reviewCount = 0,
  });

  final String uuid;
  final String email;
  final String displayName;
  final String phone;
  final String? avatar;
  final String bio;
  final bool isVerified;
  final bool isBusiness;
  final int reviewCount;

  String get initials {
    final name = displayName.trim();
    if (name.isEmpty) return '?';
    final parts = name
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    uuid: json['uuid'] as String,
    email: json['email'] as String? ?? '',
    displayName: json['display_name'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
    avatar: json['avatar'] as String?,
    bio: json['bio'] as String? ?? '',
    isVerified: json['is_verified'] as bool? ?? false,
    isBusiness: json['is_business'] as bool? ?? false,
    reviewCount: json['review_count'] as int? ?? 0,
  );
}
