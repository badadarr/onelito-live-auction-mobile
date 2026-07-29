import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/environment_config.dart';
import '../../core/constants/network_config.dart';
import '../../core/network/network_helper.dart';
import '../../core/network/server_validator.dart';
import 'providers.dart';

enum DiscoveryStatus {
  initial,
  checkingWifi,
  wifiNotConnected,
  scanningNetwork,
  validatingServer,
  connected,
  serverNotFound,
  enteredAddressNotFound,
  error,
}

class ServerDiscoveryState extends Equatable {
  final DiscoveryStatus status;
  final String statusMessage;
  final String? activeIp;
  final List<String> detectedIps;

  const ServerDiscoveryState({
    this.status = DiscoveryStatus.initial,
    this.statusMessage = '',
    this.activeIp,
    this.detectedIps = const [],
  });

  ServerDiscoveryState copyWith({
    DiscoveryStatus? status,
    String? statusMessage,
    String? activeIp,
    List<String>? detectedIps,
  }) {
    return ServerDiscoveryState(
      status: status ?? this.status,
      statusMessage: statusMessage ?? this.statusMessage,
      activeIp: activeIp ?? this.activeIp,
      detectedIps: detectedIps ?? this.detectedIps,
    );
  }

  @override
  List<Object?> get props => [status, statusMessage, activeIp, detectedIps];
}

class ServerDiscoveryController extends Notifier<ServerDiscoveryState> {
  late ServerValidator _validator;

  @override
  ServerDiscoveryState build() {
    _validator = ref.watch(serverValidatorProvider);
    return const ServerDiscoveryState();
  }

  /// Execute Explicit Server Connection Workflow (DevBadar Spec)
  Future<void> startDiscovery({String? manualIp}) async {
    state = state.copyWith(
      status: DiscoveryStatus.checkingWifi,
      statusMessage: 'Checking WiFi connection...',
    );

    // 1. Manual Inputted IP check (if provided by operator)
    if (manualIp != null && manualIp.trim().isNotEmpty) {
      final target = manualIp.trim();
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Validating entered IP ($target)...',
      );

      final isApi = await _validator.isApiReachable(target);
      final isWs = await _validator.isWebSocketReachable(target);

      if (isApi || isWs) {
        await _applyAndSaveIp(target);
        return;
      } else {
        state = state.copyWith(
          status: DiscoveryStatus.enteredAddressNotFound,
          statusMessage: 'Server at $target is not reachable on ports ${NetworkConfig.apiPort}/${NetworkConfig.socketPort}.',
        );
        return;
      }
    }

    // 2. Check WiFi Connectivity
    final isWifi = await NetworkHelper.isWifiConnected();
    if (!isWifi) {
      state = state.copyWith(
        status: DiscoveryStatus.wifiNotConnected,
        statusMessage: 'WiFi not connected. Please connect to LAN/WiFi.',
      );
      return;
    }

    // 3. Saved IP Check (SharedPreferences)
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString(NetworkConfig.prefKeySavedIp);
    if (savedIp != null && savedIp.isNotEmpty) {
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Checking saved server IP ($savedIp)...',
      );

      final isApi = await _validator.isApiReachable(savedIp);
      final isWs = await _validator.isWebSocketReachable(savedIp);
      if (isApi || isWs) {
        await _applyAndSaveIp(savedIp);
        return;
      }
    }

    // 4. Priority IP Check (DevBadar Host: 192.168.100.211)
    if (NetworkConfig.priorityIp.isNotEmpty) {
      final targetIp = NetworkConfig.priorityIp;
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Checking server IP ($targetIp)...',
      );

      final isApi = await _validator.isApiReachable(targetIp);
      final isWs = await _validator.isWebSocketReachable(targetIp);

      if (isApi || isWs) {
        await _applyAndSaveIp(targetIp);
        return;
      }
    }

    // Explicit IP not reachable -> ask user to enter IP manually (Subnet scan disabled by backend directive)
    state = state.copyWith(
      status: DiscoveryStatus.serverNotFound,
      statusMessage: 'Server 192.168.100.211 not reachable. Please verify server IP or enter manually.',
    );
  }

  /// Apply discovered IP to ApiClient and WebSocketClient and persist in SharedPreferences
  Future<void> _applyAndSaveIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(NetworkConfig.prefKeySavedIp, ip);

    final env = EnvironmentConfig(
      baseUrl: 'http://$ip:${NetworkConfig.apiPort}/api/v1',
      reverbAppKey: NetworkConfig.socketAppKey,
      reverbHost: ip,
      reverbPort: NetworkConfig.socketPort,
      reverbUseTLS: false,
    );

    // Update clients
    ref.read(apiClientProvider).updateBaseUrl(env.baseUrl);
    ref.read(webSocketClientProvider).updateServerConfig(env);


    debugPrint('Server discovery successful! Active IP: $ip');

    state = state.copyWith(
      status: DiscoveryStatus.connected,
      statusMessage: 'Connected to server: $ip',
      activeIp: ip,
    );
  }
}

final serverDiscoveryProvider =
    NotifierProvider<ServerDiscoveryController, ServerDiscoveryState>(() {
  return ServerDiscoveryController();
});
