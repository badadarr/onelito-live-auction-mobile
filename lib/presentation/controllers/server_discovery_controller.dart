import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/environment_config.dart';
import '../../core/constants/network_config.dart';
import '../../core/network/network_helper.dart';
import '../../core/network/server_discovery.dart';
import '../../core/network/server_validator.dart';
import 'auction_controller.dart';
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
  final _discoveryService = ServerDiscoveryService();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  ServerDiscoveryState build() {
    _validator = ref.watch(serverValidatorProvider);
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
    });

    _initNetworkListener();
    return const ServerDiscoveryState();
  }

  /// Automatically listen to network changes via connectivity_plus
  void _initNetworkListener() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      if (results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet)) {
        debugPrint(
            'Network change detected (Wi-Fi/Ethernet). Triggering auto-rediscovery...');
        startDiscovery();
      }
    });
  }

  /// Execute Automatic Server Discovery Workflow per DevBadar §2.4.D:
  /// 1. Saved IP -> 2. UDP Probe -> 3. Passive UDP Beacon -> 4. Priority/Manual IP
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
      if (isApi) {
        await _applyAndSaveIp(target);
        return;
      } else {
        state = state.copyWith(
          status: DiscoveryStatus.enteredAddressNotFound,
          statusMessage:
              'Server at $target is not reachable on port ${NetworkConfig.apiPort}.',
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

    // Step 1: Check Saved IP from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString(NetworkConfig.prefKeySavedIp);
    if (savedIp != null && savedIp.isNotEmpty) {
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Checking saved server IP ($savedIp)...',
      );

      final isApi = await _validator.isApiReachable(savedIp);
      if (isApi) {
        await _applyAndSaveIp(savedIp);
        return;
      }
    }

    // Step 2: UDP Probe (sends probe packet to 255.255.255.255:41234 per DevBadar §2.4.B)
    state = state.copyWith(
      status: DiscoveryStatus.scanningNetwork,
      statusMessage: 'Sending UDP Probe to discover server...',
    );

    final probedServer =
        await _discoveryService.probeServer(timeout: const Duration(seconds: 3));
    if (probedServer != null) {
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Validating probed server IP (${probedServer.host})...',
      );
      final isApi = await _validator.isApiReachable(probedServer.host);
      if (isApi) {
        await _applyAndSaveIp(probedServer.host);
        return;
      }
    }

    // Step 3: Listen for passive UDP Beacon (port 41234 per DevBadar §2.4.A)
    state = state.copyWith(
      status: DiscoveryStatus.scanningNetwork,
      statusMessage: 'Listening for server UDP Beacon...',
    );

    final beaconServer = await _discoveryService
        .listenForBeacon(timeout: const Duration(seconds: 4));
    if (beaconServer != null) {
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Validating beacon server IP (${beaconServer.host})...',
      );
      final isApi = await _validator.isApiReachable(beaconServer.host);
      if (isApi) {
        await _applyAndSaveIp(beaconServer.host);
        return;
      }
    }

    // Step 4: Priority IP Check (DevBadar Host: 192.168.100.211)
    if (NetworkConfig.priorityIp.isNotEmpty) {
      final targetIp = NetworkConfig.priorityIp;
      state = state.copyWith(
        status: DiscoveryStatus.validatingServer,
        statusMessage: 'Checking priority server IP ($targetIp)...',
      );

      final isApi = await _validator.isApiReachable(targetIp);
      if (isApi) {
        await _applyAndSaveIp(targetIp);
        return;
      }
    }

    // Server not found -> prompt user to enter IP manually
    state = state.copyWith(
      status: DiscoveryStatus.serverNotFound,
      statusMessage:
          'Server not found automatically. Please enter server IP manually.',
    );
  }

  /// Apply discovered IP, fetch dynamic Reverb config via GET /config, update ApiClient & WebSocket, and refresh lelang state
  Future<void> _applyAndSaveIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(NetworkConfig.prefKeySavedIp, ip);

    final apiClient = ref.read(apiClientProvider);
    final baseUrl = 'http://$ip:${NetworkConfig.apiPort}/api/v1';
    apiClient.updateBaseUrl(baseUrl);

    // Fetch dynamic configuration from GET /api/v1/config per DevBadar §2.4.C
    try {
      final configRes = await apiClient.getConfig();
      if (configRes['success'] == true && configRes['data'] != null) {
        final data = configRes['data'] as Map<String, dynamic>;

        // Parse & apply data.bid_increments per backend spec
        if (data['bid_increments'] != null && data['bid_increments'] is List) {
          final increments = (data['bid_increments'] as List)
              .map((n) => (n as num).toInt())
              .toList();
          ref
              .read(auctionControllerProvider.notifier)
              .updateBidIncrements(increments);
        }

        final realtime = data['realtime'] as Map<String, dynamic>?;

        if (realtime != null) {
          final env = EnvironmentConfig(
            baseUrl: data['api_base']?.toString() ?? baseUrl,
            reverbAppKey: realtime['key']?.toString() ?? NetworkConfig.socketAppKey,
            reverbHost: realtime['host']?.toString() ?? ip,
            reverbPort: (realtime['port'] as num?)?.toInt() ?? NetworkConfig.socketPort,
            reverbUseTLS: realtime['scheme']?.toString() == 'https',
          );
          ref.read(webSocketClientProvider).updateServerConfig(env);
          debugPrint('Dynamic Reverb config applied from GET /config for host: ${env.reverbHost}');
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch /config, fallback to default ports: $e');
      final fallbackEnv = EnvironmentConfig(
        baseUrl: baseUrl,
        reverbAppKey: NetworkConfig.socketAppKey,
        reverbHost: ip,
        reverbPort: NetworkConfig.socketPort,
        reverbUseTLS: false,
      );
      ref.read(webSocketClientProvider).updateServerConfig(fallbackEnv);
    }

    // Full refresh auction state via GET /events/live
    ref.read(auctionControllerProvider.notifier).refreshEvent();

    debugPrint('Server discovery successful & synced! Active IP: $ip');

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
