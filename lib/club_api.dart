import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ClubApi {
  ClubApi({Dio? transport})
    : _dio =
          transport ??
          Dio(
            BaseOptions(
              baseUrl: _defaultBaseUrl(),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Accept': 'application/json'},
            ),
          );

  static String _defaultBaseUrl() {
    final configuredUrl = const String.fromEnvironment('CLUB_API_URL').trim();
    if (configuredUrl.isNotEmpty) return configuredUrl;
    if (kIsWeb) return Uri.base.resolve('/api/v1').toString();
    if (kDebugMode &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.windows) {
      return 'http://127.0.0.1:8080/api/v1';
    }
    return '';
  }

  final Dio _dio;
  final _storage = const FlutterSecureStorage();
  String? _token;

  bool get configured => _dio.options.baseUrl.isNotEmpty;
  bool get hasSession => _token != null;

  Future<bool> hasSeenWelcome() async {
    try {
      return await _storage
              .read(key: 'club_welcome_seen')
              .timeout(const Duration(seconds: 1)) ==
          '1';
    } on Exception {
      return false;
    }
  }

  Future<void> markWelcomeSeen() async {
    try {
      await _storage
          .write(key: 'club_welcome_seen', value: '1')
          .timeout(const Duration(seconds: 1));
    } on Exception {
      // Continue using the current screen if browser storage is unavailable.
    }
  }

  Uri get webLoginUrl {
    const configured = String.fromEnvironment('CLUB_LOGIN_URL');
    return configured.isNotEmpty
        ? Uri.parse(configured)
        : Uri.parse(_dio.options.baseUrl).resolve('/login');
  }

  Future<Map<String, dynamic>> redeemWebLogin(
    String code,
    CancelToken cancel,
  ) async {
    return _saveSession(
      await request('POST', '/auth/web-login', cancel, data: {'code': code}),
    );
  }

  Future<Map<String, dynamic>?> restore(CancelToken cancel) async {
    if (!configured) return null;
    if (_token == null) {
      try {
        _token = await _storage.read(key: 'club_session');
      } catch (_) {
        if (!kIsWeb) rethrow;
      }
    }
    if (_token == null) return null;
    return Map<String, dynamic>.from(await request('GET', '/auth/me', cancel));
  }

  Future<Map<String, dynamic>> authenticate(
    Map<String, dynamic> credentials,
    CancelToken cancel, {
    required bool register,
  }) async {
    return _saveSession(
      await request(
        'POST',
        register ? '/auth/register' : '/auth/login',
        cancel,
        data: credentials,
      ),
    );
  }

  Future<Map<String, dynamic>> _saveSession(dynamic session) async {
    final token = session['token'] as String;
    try {
      await _storage.write(key: 'club_session', value: token);
    } catch (_) {
      if (!kIsWeb) rethrow;
    }
    _token = token;
    return Map<String, dynamic>.from(session['user'] as Map);
  }

  Future<void> clear() async {
    _token = null;
    try {
      await _storage.delete(key: 'club_session');
    } catch (_) {
      if (!kIsWeb) rethrow;
    }
  }

  Future<Uint8List?> loadAvatar(CancelToken cancel) async {
    try {
      final response = await _dio.get<Uint8List>(
        '/profile/avatar',
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {
            'Accept': 'application/json',
            if (_token != null) 'Authorization': 'Bearer $_token',
          },
        ),
      );
      return response.data;
    } on DioException {
      return null;
    }
  }

  Future<dynamic> request(
    String method,
    String path,
    CancelToken cancel, {
    Object? data,
    int? page,
  }) async {
    if (!configured) throw StateError('CLUB_API_URL тохируулаагүй байна.');
    try {
      final response = await _dio.request<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: {if (page != null) 'page': page},
        options: Options(
          method: method,
          headers: {if (_token != null) 'Authorization': 'Bearer $_token'},
        ),
        cancelToken: cancel,
      );
      return response.data?['data'];
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 && _token != null) {
        await clear();
      }
      rethrow;
    }
  }
}
