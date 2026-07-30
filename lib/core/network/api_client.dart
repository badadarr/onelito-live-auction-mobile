import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/environment_config.dart';
import '../constants/network_config.dart';

class ApiClient {
  String baseUrl;
  late Dio _dio;

  ApiClient({
    EnvironmentConfig? config,
  }) : baseUrl = config?.baseUrl ?? EnvironmentConfig.dev.baseUrl {
    _dio = _createDio();
  }

  Dio _createDio() {
    final options = BaseOptions(
      baseUrl: baseUrl,
      headers: {
        'Accept': 'application/json', // WAJIB untuk Laravel API response format
        'Content-Type': 'application/json',
        'X-Device-Name': NetworkConfig.deviceName, // Monitoring header per DevBadar §2.3
      },
      connectTimeout: const Duration(seconds: 8), // Fast 8s timeout for live auction
      receiveTimeout: const Duration(seconds: 8),
      sendTimeout: const Duration(seconds: 8),
      responseType: ResponseType.json,
      validateStatus: (status) => status != null && status < 500, // Return 4xx status JSON without throwing DioException
    );

    final dio = Dio(options);
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        debugPrint('*** HTTP Request: ${options.method} ${options.baseUrl}${options.path}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        debugPrint('*** HTTP Response [${response.statusCode}]: ${response.requestOptions.path}');
        if (response.data is String) {
          try {
            response.data = jsonDecode(response.data);
          } catch (_) {}
        }
        return handler.next(response);
      },
      onError: (DioException e, handler) {
        debugPrint('*** HTTP Error [${e.response?.statusCode}]: ${e.message} on ${e.requestOptions.path}');
        return handler.next(e);
      },
    ));
    return dio;
  }

  void updateBaseUrl(String newBaseUrl) {
    var formattedUrl = newBaseUrl.trim();
    if (!formattedUrl.startsWith('http://') && !formattedUrl.startsWith('https://')) {
      formattedUrl = 'http://$formattedUrl:${NetworkConfig.apiPort}/api/v1';
    }
    baseUrl = formattedUrl;
    _dio.options.baseUrl = formattedUrl;
  }

  Future<Map<String, dynamic>> validateHealth() async {
    final rootUrl = baseUrl.replaceAll('/api/v1', '');
    final response = await _dio.get('$rootUrl/up');
    if (response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return {'status': 'up', 'raw': response.data};
  }

  /// GET /config — dynamic Reverb & server configuration per DevBadar §2.4.C
  Future<Map<String, dynamic>> getConfig() async {
    final response = await _dio.get('/config');
    if (response.data is String) {
      return jsonDecode(response.data as String) as Map<String, dynamic>;
    }
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getLiveEvent() async {
    final response = await _dio.get('/events/live');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getEventDetail(int eventId) async {
    final response = await _dio.get('/events/$eventId');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> triggerItem(int eventId, int itemId) async {
    final response = await _dio.post('/events/$eventId/items/$itemId/trigger');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> placeBid({
    required int eventId,
    required int itemId,
    required int price,
    String? bidderName,
    required int expectedPrice,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post(
      '/events/$eventId/items/$itemId/price',
      data: {
        'price': price,
        'bidder_name': bidderName ?? '',
        'expected_price': expectedPrice,
        'idempotency_key': idempotencyKey,
        'device_name': NetworkConfig.deviceName, // Audit log parameter per DevBadar spec
      },
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> undoBid({
    required int eventId,
    required int itemId,
    required int expectedPrice,
  }) async {
    final response = await _dio.post(
      '/events/$eventId/items/$itemId/price/undo',
      data: {
        'expected_price': expectedPrice,
        'device_name': NetworkConfig.deviceName,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> closeItem({
    required int eventId,
    required int itemId,
    required String status, // 'sold' or 'passed'
    String? winnerName,
    required int expectedPrice,
  }) async {
    final Map<String, dynamic> body = {
      'status': status,
      'expected_price': expectedPrice,
      'device_name': NetworkConfig.deviceName,
    };

    if (status == 'sold' && winnerName != null && winnerName.isNotEmpty) {
      body['winner_name'] = winnerName;
    }

    final response = await _dio.post(
      '/events/$eventId/items/$itemId/close',
      data: body,
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getItemLogs(int eventId, int itemId) async {
    final response = await _dio.get('/events/$eventId/items/$itemId/logs');
    return response.data as Map<String, dynamic>;
  }
}
