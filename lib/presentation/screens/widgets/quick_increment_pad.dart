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

    final increments = state.value?.bidIncrements ?? const [100000, 500000, 1000000];

    final isClosed = currentItem?.isClosed ?? false;
    final canBid = currentItem != null && currentItem.isLive && !isClosed;

    return Column(
      children: [
        // Quick Increments Bar (Disabled if item is closed / sold / passed)
        if (isClosed)
          Card(
            color: Colors.red[900]?.withValues(alpha: 0.3),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock, size: 32, color: Colors.redAccent),
                    const SizedBox(height: 6),
                    Text(
                      'Lelang Ikan Ini Sudah Selesai (${currentItem?.statusLabel.toUpperCase() ?? "TUTUP"})',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Aksi bid dan penutupan tidak tersedia untuk item ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (increments.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Column(
              children: [
                // Row 1: Top 2 Increments (+100 rb & +500 rb)
                Row(
                  children: [
                    if (increments.isNotEmpty)
                      Expanded(
                        child: _buildIncBtn(
                          ref,
                          context,
                          increments[0],
                          compactFormatter,
                          canBid,
                        ),
                      ),
                    if (increments.length > 1) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildIncBtn(
                          ref,
                          context,
                          increments[1],
                          compactFormatter,
                          canBid,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                // Row 2: 3rd Increment (+1 Jt Full Width)
                if (increments.length > 2)
                  _buildIncBtn(
                    ref,
                    context,
                    increments[2],
                    compactFormatter,
                    canBid,
                    isFullWidth: true,
                  ),
              ],
            ),
          )
        else
          Card(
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
                            final totalLogs = data.bidHistory.length;
                            return ListView.builder(
                              itemCount: totalLogs,
                              itemBuilder: (context, index) {
                                final log = data.bidHistory[index];
                                final isLatest = index == 0;
                                final sequentialNum = totalLogs - index;

                                final String labelDisplay = (log.bidderName !=
                                            null &&
                                        log.bidderName!.isNotEmpty)
                                    ? '[#${log.bidderName}]'
                                    : 'Bid #$sequentialNum';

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
                                      '$labelDisplay \u2192 ${currencyFormatter.format(log.price)}',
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

  Widget _buildIncBtn(
    WidgetRef ref,
    BuildContext context,
    int amountInc,
    NumberFormat compactFormatter,
    bool canBid, {
    bool isFullWidth = false,
  }) {
    return SizedBox(
      height: 70,
      width: isFullWidth ? double.infinity : null,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: canBid ? Colors.blue[800] : Colors.grey[800],
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        // Instantly place bid when quick increment button is tapped
        onPressed: !canBid
            ? null
            : () async {
                final currentState =
                    ref.read(auctionControllerProvider).value;
                final activeItem = currentState?.currentItem;
                if (activeItem != null) {
                  final newAmount =
                      activeItem.currentPrice + amountInc;

                  final res = await ref
                      .read(auctionControllerProvider.notifier)
                      .placeBid('', newAmount);

                  if (context.mounted) {
                    ref.read(numpadControllerProvider.notifier).onClear();
                    if (res['success'] == false) {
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
                }
              },
        child: Text(
          '+${compactFormatter.format(amountInc)}',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: canBid ? Colors.white : Colors.white38,
          ),
        ),
      ),
    );
  }
}
