import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/auction_controller.dart';
import '../../controllers/numpad_controller.dart';

class QuickIncrementPadWidget extends ConsumerWidget {
  const QuickIncrementPadWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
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
    final increments = inc > 0 ? [inc, inc * 2, inc * 5, inc * 10] : <int>[];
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
                      onPressed: !canBid
                          ? null
                          : () {
                              final currentState =
                                  ref.read(auctionControllerProvider).value;
                              final activeItem = currentState?.currentItem;
                              if (activeItem != null) {
                                final newAmount =
                                    activeItem.currentPrice + amountInc;
                                ref
                                    .read(numpadControllerProvider.notifier)
                                    .setAmount(newAmount);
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
                    'Quick Increments disembunyikan (Admin belum mengisi kelipatan bid di server). Gunakan Numpad Manual.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.amberAccent, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),

        const SizedBox(height: 8),

        // Bid History Feed (Server Logs)
        Expanded(
          flex: 3,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Riwayat Bid (Server Logs)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Divider(height: 8),
                  Expanded(
                    child: Consumer(
                      builder: (context, ref, child) {
                        return state.maybeWhen(
                          data: (data) {
                            if (data.bidHistory.isEmpty) {
                              return const Center(
                                child: Text(
                                  'Belum ada bid untuk ikan ini',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 13,
                                  ),
                                ),
                              );
                            }
                            return ListView.builder(
                              itemCount: data.bidHistory.length,
                              itemBuilder: (context, index) {
                                final log = data.bidHistory[index];
                                final isLatest = index == 0;
                                return ListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                  ),
                                  leading: Icon(
                                    Icons.person,
                                    color: isLatest ? Colors.green : Colors.grey,
                                    size: 18,
                                  ),
                                  title: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      '[#${log.bidderName ?? "?"}] \u2192 ${currencyFormatter.format(log.price)}',
                                      style: TextStyle(
                                        fontWeight: isLatest
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: isLatest ? 15 : 13,
                                        color: isLatest
                                            ? Colors.white
                                            : Colors.grey[400],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                          orElse: () => const SizedBox(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
