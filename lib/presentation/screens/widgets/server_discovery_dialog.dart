import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/server_discovery_controller.dart';

class ServerDiscoveryDialog extends ConsumerStatefulWidget {
  const ServerDiscoveryDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const ServerDiscoveryDialog(),
    );
  }

  @override
  ConsumerState<ServerDiscoveryDialog> createState() =>
      _ServerDiscoveryDialogState();
}

class _ServerDiscoveryDialogState
    extends ConsumerState<ServerDiscoveryDialog> {
  final _ipController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discoveryState = ref.watch(serverDiscoveryProvider);
    final isLoading = discoveryState.status == DiscoveryStatus.checkingWifi ||
        discoveryState.status == DiscoveryStatus.scanningNetwork ||
        discoveryState.status == DiscoveryStatus.validatingServer;

    final isConnected = discoveryState.status == DiscoveryStatus.connected;

    return AlertDialog(
      title: Row(
        children: [
          Icon(
            isConnected ? Icons.check_circle : Icons.wifi_find,
            color: isConnected ? Colors.green : Colors.blueAccent,
          ),
          const SizedBox(width: 10),
          Text(isConnected ? 'Server Connected' : 'Server Connection & Discovery'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isLoading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 16),
            ],
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isConnected ? Colors.green : Colors.white12,
                ),
              ),
              child: Text(
                discoveryState.statusMessage.isNotEmpty
                    ? discoveryState.statusMessage
                    : 'Initializing server discovery...',
                style: TextStyle(
                  color: isConnected ? Colors.greenAccent : Colors.white70,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!isLoading) ...[
              const Text(
                'Manual Server IP Override:',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ipController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. 192.168.1.50',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.all(12),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    onPressed: () {
                      final manualIp = _ipController.text.trim();
                      ref
                          .read(serverDiscoveryProvider.notifier)
                          .startDiscovery(manualIp: manualIp);
                    },
                    child: const Text('Connect'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!isLoading) ...[
          OutlinedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Auto Rescan Subnet'),
            onPressed: () {
              ref
                  .read(serverDiscoveryProvider.notifier)
                  .startDiscovery();
            },
          ),
        ],
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isConnected ? Colors.green : Colors.grey[700],
          ),
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text(isConnected ? 'Done' : 'Close'),
        ),
      ],
    );
  }
}
