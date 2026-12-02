import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Set at build time: flutter run --dart-define=API_BASE_URL=https://example.com/api/v1
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://friptrading.com/api/v1');

/// Readable error carrying server validation messages per field.
class ApiException implements Exception {
  ApiException(this.message, {this.status, this.fieldErrors = const {}});
  final String message;
  final int? status;
  final Map<String, String> fieldErrors;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.onUnauthorized}) {
    dio = Dio(BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
    ));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, h) async {
        final token = await _storage.read(key: _tokenKey);
        if (token != null) o.headers['Authorization'] = 'Bearer $token';
        o.headers['Accept-Language'] = locale;
        h.next(o);
      },
      onError: (e, h) {
        // Auto-logout on 401 (except on the login call itself).
        if (e.response?.statusCode == 401 && !e.requestOptions.path.endsWith('/login')) {
          onUnauthorized();
        }
        h.next(e);
      },
    ));
  }

  static const _tokenKey = 'auth_token';
  final _storage = const FlutterSecureStorage();
  final void Function() onUnauthorized;
  late final Dio dio;
  String locale = 'en';

  Future<String?> get token => _storage.read(key: _tokenKey);
  Future<void> saveToken(String t) => _storage.write(key: _tokenKey, value: t);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  /// Runs a request and returns the envelope's `data`. Errors become [ApiException].
  Future<dynamic> call(Future<Response> Function(Dio dio) req) async {
    try {
      final res = await req(dio);
      return _unwrap(res).data;
    } on DioException catch (e) {
      throw _toException(e);
    }
  }

  /// Like [call] but returns data together with pagination meta.
  Future<({dynamic data, Map<String, dynamic> meta})> callPaged(Future<Response> Function(Dio dio) req) async {
    try {
      final res = await req(dio);
      final body = res.data as Map<String, dynamic>;
      return (data: body['data'], meta: (body['meta'] is Map ? Map<String, dynamic>.from(body['meta']) : <String, dynamic>{}));
    } on DioException catch (e) {
      throw _toException(e);
    }
  }

  Response _unwrap(Response r) => Response(requestOptions: r.requestOptions, data: (r.data as Map<String, dynamic>)['data']);

  ApiException _toException(DioException e) {
    final body = e.response?.data;
    if (body is Map) {
      final fields = <String, String>{};
      final data = body['data'];
      if (data is Map) {
        data.forEach((k, v) => fields[k.toString()] = v is List && v.isNotEmpty ? v.first.toString() : v.toString());
      }
      return ApiException(body['message']?.toString() ?? 'Error', status: e.response?.statusCode, fieldErrors: fields);
    }
    return ApiException(
      e.type == DioExceptionType.connectionError || e.type == DioExceptionType.connectionTimeout
          ? 'network_error'
          : 'unknown_error',
      status: e.response?.statusCode,
    );
  }
}
