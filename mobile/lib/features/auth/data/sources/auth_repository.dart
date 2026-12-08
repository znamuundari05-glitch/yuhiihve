import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../models/app_user.dart';

class AuthRepository {
  const AuthRepository(this._client, this._tokens);

  final ApiClient _client;
  final TokenStorage _tokens;

  Future<AppUser> register({
    required String email,
    required String password,
    required String passwordConfirm,
    String? displayName,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiConfig.register,
      data: {
        'email': email,
        'password': password,
        'password_confirm': passwordConfirm,
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
      },
    );

    final tokens = data['tokens'] as Map<String, dynamic>;
    await _tokens.save(
      access: tokens['access'] as String,
      refresh: tokens['refresh'] as String,
    );
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final data = await _client.post<Map<String, dynamic>>(
      ApiConfig.login,
      data: {'email': email, 'password': password},
    );
    await _tokens.save(
      access: data['access'] as String,
      refresh: data['refresh'] as String,
    );
    return me();
  }

  Future<AppUser> me() async {
    final data = await _client.get<Map<String, dynamic>>(ApiConfig.me);
    return AppUser.fromJson(data);
  }

  Future<AppUser> updateProfile({
    String? displayName,
    String? phone,
    String? bio,
  }) async {
    final data = await _client.patch<Map<String, dynamic>>(
      ApiConfig.me,
      data: {
        if (displayName != null) 'display_name': displayName,
        if (phone != null) 'phone': phone,
        if (bio != null) 'bio': bio,
      },
    );
    return AppUser.fromJson(data);
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _client.post(
      ApiConfig.changePassword,
      data: {'old_password': oldPassword, 'new_password': newPassword},
    );
  }

  Future<void> logout() async {
    final refresh = await _tokens.readRefresh();
    if (refresh != null) {
      try {
        await _client.post(ApiConfig.logout, data: {'refresh': refresh});
      } catch (_) {
        // Сервер амжилтгүй болсон ч локал токеноо арилгана
      }
    }
    await _tokens.clear();
  }

  Future<bool> get hasSession => _tokens.hasTokens;
}
