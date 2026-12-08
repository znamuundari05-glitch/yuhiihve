import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage.dart';
import 'api_client.dart';

/// Токены сан — бүх аппад ганц инстанс.
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Тохируулсан HTTP клиент.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(tokenStorage: ref.watch(tokenStorageProvider));
});
