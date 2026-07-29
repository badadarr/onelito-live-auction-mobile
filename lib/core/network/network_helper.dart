import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';

class NetworkHelper {
  /// Check whether device is connected to Wi-Fi
  static Future<bool> isWifiConnected() async {
    try {
      final List<ConnectivityResult> results =
          await Connectivity().checkConnectivity();
      return results.contains(ConnectivityResult.wifi);
    } catch (e) {
      debugPrint('Error checking WiFi connectivity: $e');
      return false;
    }
  }

  /// Retrieve device local Wi-Fi IP address (e.g. 192.168.1.50)
  static Future<String?> scanWifiAddress() async {
    try {
      return await NetworkInfo().getWifiIP();
    } catch (e) {
      debugPrint('Error getting WiFi IP: $e');
      return null;
    }
  }

  /// Scan subnet (1-254) for open port in batches of 50 to avoid timeout overhead
  static Future<List<String>> scanNetwork({
    required int port,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final String? ip = await scanWifiAddress();
    debugPrint('WiFi IP: $ip');

    if (ip == null || ip.isEmpty) {
      debugPrint('No Wi-Fi IP found. Ensure device is connected to network.');
      return [];
    }

    final int lastDotIndex = ip.lastIndexOf('.');
    if (lastDotIndex == -1) return [];

    final String subnet = ip.substring(0, lastDotIndex);
    debugPrint('Scanning subnet $subnet for port $port...');

    List<String> detectedIps = [];
    const int batchSize = 50;

    for (int batchStart = 1; batchStart <= 254; batchStart += batchSize) {
      List<Future<String?>> scanBatch = [];

      for (int i = batchStart; i < batchStart + batchSize && i <= 254; i++) {
        final String targetIp = '$subnet.$i';
        scanBatch.add(_scanHost(targetIp, port, timeout));
      }

      List<String?> batchResults = await Future.wait(scanBatch);
      detectedIps.addAll(batchResults.whereType<String>());
    }

    debugPrint('Scan completed on port $port. Found ${detectedIps.length} open hosts.');
    return detectedIps;
  }

  static Future<String?> _scanHost(
      String ip, int port, Duration timeout) async {
    try {
      final Socket socket = await Socket.connect(ip, port, timeout: timeout);
      socket.destroy();
      return ip;
    } catch (_) {
      return null; // Host closed or timed out
    }
  }

  /// Returns intersection of two lists of IP addresses
  static List<String> getCommonIps(List<String> list1, List<String> list2) {
    return list1.toSet().intersection(list2.toSet()).toList();
  }

  /// Validates IPv4 format
  static bool validateIpAddress(String ip) {
    final regex = RegExp(r'^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$');
    if (!regex.hasMatch(ip)) return false;

    try {
      return ip
          .split('.')
          .map(int.parse)
          .every((part) => part >= 0 && part <= 255);
    } catch (_) {
      return false;
    }
  }
}
