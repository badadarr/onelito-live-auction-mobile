import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../constants/network_config.dart';

class ServerValidator {
  final int apiPort;
  final int socketPort;
  final String socketAppKey;
  final String healthCheckPath;

  ServerValidator({
    this.apiPort = NetworkConfig.apiPort,
    this.socketPort = NetworkConfig.socketPort,
    this.socketAppKey = NetworkConfig.socketAppKey,
    this.healthCheckPath = NetworkConfig.healthCheckPath,
  });

  /// Check REST API health endpoint reachability
  Future<bool> isApiReachable(String ip) async {
    try {
      debugPrint('Validating REST API on http://$ip:$apiPort$healthCheckPath');
      final response = await Dio().get(
        'http://$ip:$apiPort$healthCheckPath',
        options: Options(
          sendTimeout: NetworkConfig.connectTimeout,
          receiveTimeout: NetworkConfig.connectTimeout,
        ),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('REST API validation failed for $ip:$apiPort: $e');
      return false;
    }
  }

  /// Check WebSocket connection reachability
  Future<bool> isWebSocketReachable(String ip) async {
    try {
      final wsUri = Uri.parse('ws://$ip:$socketPort/app/$socketAppKey');
      debugPrint('Validating WebSocket on $wsUri');
      final channel = WebSocketChannel.connect(wsUri);
      await channel.ready.timeout(const Duration(seconds: 3));
      await channel.sink.close();
      return true;
    } catch (e) {
      debugPrint('WebSocket validation failed for $ip:$socketPort: $e');
      return false;
    }
  }
}
