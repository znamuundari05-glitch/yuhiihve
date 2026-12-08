import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// JWT токеныг хадгална.
///
/// Санах ойд үргэлж хадгалж, төхөөрөмжийн аюулгүй санд НЭМЭЛТЭЭР бичнэ.
///
/// Яагаад ингэв: `flutter_secure_storage` зарим орчинд (ялангуяа вэб дээр
/// `window.crypto.subtle` байхгүй эсвэл хаалттай үед) алдаа шиднэ. Өмнө нь
/// эдгээр алдааг барьдаггүй байсан тул нэвтэрсний дараа HTTP interceptor
/// доторх токен унших мөр унаж, апп бүхэлдээ хүсэлт илгээхээ больж байв.
///
/// Одоо аюулгүй сан ажиллахгүй бол тухайн сешн санах ойгоор үргэлжилнэ —
/// хэрэглэгч аппаа хаатал нэвтэрсэн хэвээр байна, зүгээр л дараагийн удаа
/// дахин нэвтрэх шаардлагатай болно.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  String? _access;
  String? _refresh;

  /// Аюулгүй сангаас уншихыг нэг удаа оролдсон эсэх.
  bool _loaded = false;

  /// Аюулгүй сан энэ төхөөрөмж дээр ажиллахгүй нь тогтоогдсон эсэх.
  bool _persistenceBroken = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      _access = await _storage.read(key: _accessKey);
      _refresh = await _storage.read(key: _refreshKey);
    } catch (e) {
      _persistenceBroken = true;
      debugPrint(
        'TokenStorage: аюулгүй сангаас уншиж чадсангүй ($e). '
        'Токеныг зөвхөн санах ойд хадгална.',
      );
    }
  }

  Future<String?> readAccess() async {
    await _ensureLoaded();
    return _access;
  }

  Future<String?> readRefresh() async {
    await _ensureLoaded();
    return _refresh;
  }

  Future<void> save({required String access, required String refresh}) async {
    await _ensureLoaded();
    _access = access;
    _refresh = refresh;
    await _write(_accessKey, access);
    await _write(_refreshKey, refresh);
  }

  Future<void> saveAccess(String access) async {
    await _ensureLoaded();
    _access = access;
    await _write(_accessKey, access);
  }

  Future<void> clear() async {
    _access = null;
    _refresh = null;
    _loaded = true;
    if (_persistenceBroken) return;
    try {
      await _storage.delete(key: _accessKey);
      await _storage.delete(key: _refreshKey);
    } catch (e) {
      debugPrint('TokenStorage: устгаж чадсангүй ($e)');
    }
  }

  Future<bool> get hasTokens async => (await readRefresh()) != null;

  /// Аюулгүй сан руу бичих — амжилтгүй болсон ч апп үргэлжилнэ.
  Future<void> _write(String key, String value) async {
    if (_persistenceBroken) return;
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      _persistenceBroken = true;
      debugPrint(
        'TokenStorage: аюулгүй санд бичиж чадсангүй ($e). '
        'Токеныг зөвхөн санах ойд хадгална.',
      );
    }
  }
}
