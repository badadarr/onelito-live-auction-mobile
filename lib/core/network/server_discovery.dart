import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class DiscoveredServer {
  final String apiBase; // e.g. http://192.168.100.211:8000/api/v1
  final String host; // e.g. 192.168.100.211
  final int apiPort;

  DiscoveredServer({
    required this.apiBase,
    required this.host,
    this.apiPort = 8000,
  });
}

class ServerDiscoveryService {
  final int discoveryPort;

  ServerDiscoveryService({this.discoveryPort = 41234});

  /// Send UDP Probe ({"probe": "onelito-koi-auction"}) to 255.255.255.255:41234
  /// and extract server host IP from datagram.address.address per DevBadar spec §2.4.A
  Future<DiscoveredServer?> probeServer({Duration timeout = const Duration(seconds: 3)}) async {
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      final probeMsg = utf8.encode(jsonEncode({'probe': 'onelito-koi-auction'}));
      socket.send(probeMsg, InternetAddress('255.255.255.255'), discoveryPort);

      final completer = Completer<DiscoveredServer?>();
      Timer? timer;
      StreamSubscription? sub;

      timer = Timer(timeout, () {
        if (!completer.isCompleted) {
          sub?.cancel();
          socket.close();
          completer.complete(null);
        }
      });

      sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            try {
              final payload = jsonDecode(utf8.decode(datagram.data));
              if (payload['service'] == 'onelito-koi-auction') {
                // Sender IP address is extracted from datagram.address.address
                final host = datagram.address.address;
                final scheme = payload['api_scheme'] ?? 'http';
                final port = payload['api_port'] ?? 8000;
                final path = payload['api_path'] ?? '/api/v1';

                timer?.cancel();
                sub?.cancel();
                socket.close();

                if (!completer.isCompleted) {
                  completer.complete(DiscoveredServer(
                    apiBase: '$scheme://$host:$port$path',
                    host: host,
                    apiPort: (port as num).toInt(),
                  ));
                }
              }
            } catch (e) {
              debugPrint('Error decoding UDP discovery payload: $e');
            }
          }
        }
      });

      return await completer.future;
    } catch (e) {
      debugPrint('UDP Probe failed: $e');
      return null;
    }
  }

  /// Listen passively for server UDP Beacon broadcasts (port 41234)
  Future<DiscoveredServer?> listenForBeacon({Duration timeout = const Duration(seconds: 5)}) async {
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, discoveryPort);
      socket.broadcastEnabled = true;

      final completer = Completer<DiscoveredServer?>();
      Timer? timer;
      StreamSubscription? sub;

      timer = Timer(timeout, () {
        if (!completer.isCompleted) {
          sub?.cancel();
          socket.close();
          completer.complete(null);
        }
      });

      sub = socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            try {
              final payload = jsonDecode(utf8.decode(datagram.data));
              if (payload['service'] == 'onelito-koi-auction') {
                final host = datagram.address.address;
                final scheme = payload['api_scheme'] ?? 'http';
                final port = payload['api_port'] ?? 8000;
                final path = payload['api_path'] ?? '/api/v1';

                timer?.cancel();
                sub?.cancel();
                socket.close();

                if (!completer.isCompleted) {
                  completer.complete(DiscoveredServer(
                    apiBase: '$scheme://$host:$port$path',
                    host: host,
                    apiPort: (port as num).toInt(),
                  ));
                }
              }
            } catch (_) {}
          }
        }
      });

      return await completer.future;
    } catch (e) {
      debugPrint('UDP Beacon listener error: $e');
      return null;
    }
  }
}
