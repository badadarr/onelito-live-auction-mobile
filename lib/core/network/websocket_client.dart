import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config/environment_config.dart';

enum ConnectionStatus { connected, disconnected, reconnecting }

abstract class AuctionWebSocket {
  Stream<ConnectionStatus> get connectionStatusStream;
  Stream<Map<String, dynamic>> get eventStream;

  Future<void> connect(String channelName);
  Future<void> disconnect();
  void updateServerConfig(EnvironmentConfig env);
}

class ReverbAuctionWebSocket implements AuctionWebSocket {
  final _statusController = StreamController<ConnectionStatus>.broadcast();
  final _eventController = StreamController<Map<String, dynamic>>.broadcast();

  ConnectionStatus _currentStatus = ConnectionStatus.disconnected;
  WebSocketChannel? _channel;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  String _hostIp = EnvironmentConfig.dev.reverbHost;
  int _port = EnvironmentConfig.dev.reverbPort;
  String _socketKey = EnvironmentConfig.dev.reverbAppKey;
  bool _useTLS = EnvironmentConfig.dev.reverbUseTLS;
  String _activeChannel = 'live-display';

  @override
  Stream<ConnectionStatus> get connectionStatusStream => _statusController.stream;

  @override
  Stream<Map<String, dynamic>> get eventStream => _eventController.stream;

  @override
  void updateServerConfig(EnvironmentConfig env) {
    final hasChanged = _hostIp != env.reverbHost || _port != env.reverbPort;
    _hostIp = env.reverbHost;
    _port = env.reverbPort;
    _socketKey = env.reverbAppKey;
    _useTLS = env.reverbUseTLS;
    debugPrint('WebSocket updated Reverb config: ${_useTLS ? "wss" : "ws"}://$_hostIp:$_port/app/$_socketKey');

    // Automatically connect/reconnect when server config is updated
    if (hasChanged || _currentStatus != ConnectionStatus.connected) {
      connect(_activeChannel);
    }
  }

  @override
  Future<void> connect(String channelName) async {
    _activeChannel = channelName.isNotEmpty ? channelName : 'live-display';
    _updateStatus(ConnectionStatus.reconnecting);
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();

    // Close previous channel if open
    try {
      await _channel?.sink.close();
    } catch (_) {}

    final scheme = _useTLS ? 'wss' : 'ws';
    final wsUri = Uri.parse('$scheme://$_hostIp:$_port/app/$_socketKey');
    debugPrint('Connecting Reverb WebSocket to: $wsUri for channel: $_activeChannel');

    try {
      _channel = WebSocketChannel.connect(wsUri);

      // Non-blocking ready check with fallback so connection proceeds
      try {
        await _channel!.ready.timeout(const Duration(seconds: 4));
      } catch (e) {
        debugPrint('WebSocket ready check timeout/warning (proceeding): $e');
      }

      _updateStatus(ConnectionStatus.connected);
      debugPrint('Reverb WebSocket Connected to channel: $_activeChannel');

      // Periodic ping for Pusher protocol (keepalive)
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        if (_currentStatus == ConnectionStatus.connected && _channel != null) {
          try {
            _channel!.sink.add(jsonEncode({"event": "pusher:ping", "data": {}}));
          } catch (_) {}
        }
      });

      // Subscribe to public channel 'live-display'
      _channel!.sink.add(jsonEncode({
        "event": "pusher:subscribe",
        "data": {"channel": _activeChannel}
      }));

      // Listen to server broadcast events
      _channel!.stream.listen(
        (message) {
          try {
            final decoded = jsonDecode(message);
            final eventName = decoded['event']?.toString() ?? '';
            if (eventName.startsWith('pusher:')) return; // Ignore protocol frames

            debugPrint('Received WS Message Event: $eventName');

            // Emit server broadcast (e.g. fish.triggered, price.updated, item.closed, display.cleared)
            _eventController.add({
              'event': eventName,
              'data': decoded['data'] is String ? jsonDecode(decoded['data']) : decoded['data'],
            });
          } catch (e) {
            debugPrint('Failed to decode Reverb WS message: $e');
          }
        },
        onError: (err) {
          debugPrint('Reverb WS stream error: $err');
          _updateStatus(ConnectionStatus.disconnected);
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('Reverb WS stream closed');
          _updateStatus(ConnectionStatus.disconnected);
          _scheduleReconnect();
        },
      );
    } catch (e) {
      debugPrint('Reverb WS connection failed: $e');
      _updateStatus(ConnectionStatus.disconnected);
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () {
      if (_currentStatus != ConnectionStatus.connected) {
        debugPrint('Auto-reconnecting Reverb WebSocket to $_hostIp...');
        connect(_activeChannel);
      }
    });
  }

  @override
  Future<void> disconnect() async {
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    await _channel?.sink.close();
    _channel = null;
    _updateStatus(ConnectionStatus.disconnected);
    debugPrint('Reverb WebSocket Disconnected');
  }

  void _updateStatus(ConnectionStatus status) {
    _currentStatus = status;
    _statusController.add(status);
  }

  void dispose() {
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _statusController.close();
    _eventController.close();
  }
}
