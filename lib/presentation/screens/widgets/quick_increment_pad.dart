import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/auction_controller.dart';
import '../../controllers/numpad_controller.dart';

class QuickIncrementPadWidget extends ConsumerWidget {
  const QuickIncrementPadWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compactFormatter = NumberFormat.compactCurrency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    final state = ref.watch(auctionControllerProvider);
    final currentItem = state.when(
      data: (s) => s.currentItem,
      loading: () => null,
      error: (_, _) => null,
    );

    final inc = currentItem?.bidIncrement ?? 0;
    // ONELITO-70: Filter out 200,000 values if present
    final rawIncrements = inc > 0 ? [inc, inc * 2, inc * 5, inc * 10] : <int>[];
    final increments = rawIncrements.where((amount) => amount != 200000).toList();

    final isClosed = currentItem?.isClosed ?? false;
    final canBid = currentItem != null && currentItem.isLive && !isClosed;

    return Column(
      children: [
        // Quick Increments Grid (Disabled if item is closed / sold / passed)
        if (isClosed)
          Expanded(
            flex: 2,
            child: Card(
              color: Colors.red[900]?.withValues(alpha: 0.3),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock, size: 36, color: Colors.redAccent),
                      const SizedBox(height: 8),
                      Text(
                        'Lelang Ikan Ini Sudah Selesai (${currentItem?.statusLabel.toUpperCase() ?? "TUTUP"})',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Aksi bid dan penutupan tidak tersedia untuk item ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else if (increments.isNotEmpty)
          Expanded(
            flex: 2,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gridWidth = constraints.maxWidth;
                final gridHeight = constraints.maxHeight;
                final cellWidth = (gridWidth - 8) / 2;
                final cellHeight = (gridHeight - 6) / 2;
                final aspectRatio = (cellWidth > 0 && cellHeight > 0)
                    ? cellWidth / cellHeight
                    : 2.2;

                return GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 8,
                  childAspectRatio: aspectRatio,
                  physics: const NeverScrollableScrollPhysics(),
                  children: increments.map((amountInc) {
                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: canBid ? Colors.blue[800] : Colors.grey[800],
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      // ONELITO-69: Instantly place bid when quick increment button is tapped
                      onPressed: !canBid
                          ? null
                          : () async {
                              final currentState =
                                  ref.read(auctionControllerProvider).value;
                              final activeItem = currentState?.currentItem;
                              if (activeItem != null) {
                                final newAmount =
                                    activeItem.currentPrice + amountInc;
                                ref
                                    .read(numpadControllerProvider.notifier)
                                    .setAmount(newAmount);

                                final res = await ref
                                    .read(auctionControllerProvider.notifier)
                                    .placeBid('', newAmount);

                                if (context.mounted && res['success'] == false) {
                                  final msg = res['error']?['message']?.toString() ??
                                      res['message']?.toString() ??
                                      'Gagal menaikkan bid';
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(msg),
                                      backgroundColor: Colors.red,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              }
                            },
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            '+${compactFormatter.format(amountInc)}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: canBid ? Colors.white : Colors.white38,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          )
        else
          Expanded(
            flex: 1,
            child: Card(
              color: Colors.amber[900]?.withValues(alpha: 0.2),
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    'Kelipatan bid belum di-set admin',
                    style: TextStyle(color: Colors.amberAccent, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
