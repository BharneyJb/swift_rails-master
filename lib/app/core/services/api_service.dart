import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;
import 'storage_service.dart';
import '../utils/api_endpoints.dart';

/// What a failed request throws. [toString] is the message to show the user.
class ApiException implements Exception {
  final String message;

  /// What the server rejected, by field name (for example `password`).
  final Map<String, String> fieldErrors;

  const ApiException(this.message, [this.fieldErrors = const {}]);

  @override
  String toString() => message;
}

class ApiService extends GetxService {
  late Dio _dio;
  final StorageService _storageService = Get.find();

  Future<ApiService> init() async {
    _dio = Dio(BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Add interceptors
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        // Add auth token if available
        final token = _storageService.token;
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        debugPrint('REQUEST[${options.method}] => URI: ${options.uri}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint('RESPONSE[${response.statusCode}] => DATA: ${response.data}');
        return handler.next(response);
      },
      onError: (error, handler) {
        debugPrint(
            'ERROR[${error.response?.statusCode}] => MESSAGE: ${error.message}');
        return handler.next(error);
      },
    ));

    return this;
  }

  // GET Request
  Future<Response> get(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.get(
        endpoint,
        queryParameters: queryParameters,
        options: options,
      );
      return response;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // POST Request
  Future<Response> post(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.post(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // PUT Request
  Future<Response> put(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.put(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // DELETE Request
  Future<Response> delete(
    String endpoint, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      final response = await _dio.delete(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
      return response;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Handle errors
  ApiException _handleError(DioException error) {
    String errorMessage = '';

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        errorMessage = 'Connection timeout. Please try again.';
        break;
      case DioExceptionType.badResponse:
        errorMessage = _handleResponseError(error.response);
        break;
      case DioExceptionType.cancel:
        errorMessage = 'Request cancelled';
        break;
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        errorMessage = 'No internet connection';
        break;
      default:
        errorMessage = 'Something went wrong';
    }

    final data = error.response?.data;
    final errors = data is Map ? data['errors'] : null;
    return ApiException(errorMessage, {
      if (errors is Map)
        for (final entry in errors.entries) '${entry.key}': '${entry.value}',
    });
  }

  // Prevents multiple concurrent 401 errors from each triggering a separate
  // navigation to /login (race condition when parallel requests all expire).
  bool _isHandling401 = false;

  static const _loginEndpoints = [ApiEndpoints.login, ApiEndpoints.adminLogin];

  String _handleResponseError(Response? response) {
    if (response == null) return 'Unknown error occurred';

    switch (response.statusCode) {
      case 400:
        return response.data['message'] ?? 'Bad request';
      case 401:
        // A refused login is a wrong email or password, not an expired session
        if (_loginEndpoints.contains(response.requestOptions.path)) {
          return 'Incorrect email or password';
        }
        if (!_isHandling401) {
          _isHandling401 = true;
          _storageService.clearSession();
          Get.offAllNamed('/login');
          // Reset after navigation so future sessions work correctly
          Future.delayed(const Duration(seconds: 2), () => _isHandling401 = false);
        }
        return 'Session expired. Please login again.';
      case 403:
        return 'Access forbidden';
      case 404:
        final data = response.data;
        return (data is Map ? data['message'] : null) ?? 'Resource not found';
      case 422:
        final errors = response.data['errors'];
        return errors is Map ? errors.values.join('\n') : 'Invalid details';
      case 500:
        return 'Server error. Please try again later.';
      default:
        return response.data['message'] ?? 'Something went wrong';
    }
  }
}
