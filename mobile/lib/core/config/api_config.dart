import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// API-ийн хаяг ба эндпойнтууд.
///
/// Эхлүүлэхдээ орчинг дамжуулж болно:
///   flutter run --dart-define=API_BASE_URL=https://api.yuhiihve.mn
class ApiConfig {
  const ApiConfig._();

  /// Андройд эмулятор `localhost` руу хандаж чаддаггүй — 10.0.2.2 ашиглана.
  static String get baseUrl {
    const fromEnv = String.fromEnvironment('API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;

    if (kIsWeb) return 'http://localhost:8000/api/v1';
    if (Platform.isAndroid) return 'http://10.0.2.2:8000/api/v1';
    return 'http://localhost:8000/api/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  // --- Нэвтрэлт ---
  static const String register = '/auth/register/';
  static const String login = '/auth/login/';
  static const String refreshToken = '/auth/token/refresh/';
  static const String logout = '/auth/logout/';
  static const String me = '/auth/me/';
  static const String changePassword = '/auth/me/password/';

  // --- Газрууд ---
  static const String places = '/places/';
  static const String categories = '/places/categories/';
  static const String cuisines = '/places/cuisines/';
  static const String amenities = '/places/amenities/';
  static const String nearbyPlaces = '/places/nearby/';
  static const String featuredPlaces = '/places/featured/';
  static String placeDetail(String slug) => '/places/$slug/';

  // --- Үнэлгээ ---
  static const String reviews = '/reviews/';
  static const String myReviews = '/reviews/mine/';
  static String reviewHelpful(String uuid) => '/reviews/$uuid/helpful/';
  static String reviewReport(String uuid) => '/reviews/$uuid/report/';

  // --- Хадгалсан ---
  static const String favorites = '/favorites/';
  static const String collections = '/favorites/collections/';
  static const String myCollections = '/favorites/collections/mine/';
  static String toggleFavorite(String slug) => '/favorites/toggle/$slug/';

  // --- Рэнкинг ---
  static const String topPlaces = '/ranking/top/';
  static const String trending = '/ranking/trending/';
  static const String leaderboard = '/ranking/leaderboard/';

  // --- Хайлт ---
  static const String search = '/search/';
  static const String autocomplete = '/search/autocomplete/';
}
