import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/websocket_client.dart';
import '../../controllers/auction_controller.dart';
import '../../controllers/providers.dart';
import '../../controllers/server_discovery_controller.dart';
import 'server_discovery_dialog.dart';

class ConnectionStatusWidget extends ConsumerWidget {
  const ConnectionStatusWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(auctionControllerProvider);
    final discoveryState = ref.watch(serverDiscoveryProvider);

    return state.maybeWhen(
      data: (data) {
        Color statusColor;
        String statusText;
        IconData statusIcon;

        final isWsConnected = data.connectionStatus == ConnectionStatus.connected;
        final isSynced = data.isSyncedWithDisplay && isWsConnected;

        if (isSynced) {
          statusColor = Colors.green;
          statusText = discoveryState.activeIp != null
              ? 'Tersinkron (${discoveryState.activeIp})'
              : 'Tersinkron';
          statusIcon = Icons.wifi;
        } else if (data.connectionStatus == ConnectionStatus.reconnecting) {
          statusColor = Colors.amber[700]!;
          statusText = 'Menghubungkan WS...';
          statusIcon = Icons.wifi_protected_setup;
        } else if (data.connectionStatus == ConnectionStatus.disconnected || !isWsConnected) {
          statusColor = Colors.amber[700]!;
          statusText = 'WS Off (Tekan Reconnect)';
          statusIcon = Icons.wifi_off;
        } else {
          statusColor = Colors.red;
          statusText = 'Terputus';
          statusIcon = Icons.wifi_off;
        }

        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (!isWsConnected) {
              final activeIp = discoveryState.activeIp ?? '192.168.100.211';
              ref.read(webSocketClientProvider).connect('live-display');
              ref.read(auctionControllerProvider.notifier).refreshEvent();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Menghubungkan ulang WebSocket ke $activeIp...'),
                  duration: const Duration(seconds: 2),
                ),
              );
            } else {
              ServerDiscoveryDialog.show(context);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statusColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, color: statusColor, size: 16),
                const SizedBox(width: 8),
                Text(
                  statusText,
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
