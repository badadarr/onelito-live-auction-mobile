import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/auction_controller.dart';

class InfoPanelWidget extends ConsumerWidget {
  const InfoPanelWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auctionState = ref.watch(auctionControllerProvider);
    final currencyFormatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: auctionState.when(
          data: (state) {
            final item = state.currentItem;
            if (item == null) {
              final allClosed = state.items.isNotEmpty && state.items.every((i) => i.isClosed);
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        allClosed ? Icons.emoji_events : Icons.schedule,
                        size: 56,
                        color: allClosed ? Colors.amberAccent : Colors.blueAccent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        allClosed ? 'Semua Lelang Telah Selesai' : 'Menunggu Tayangan Ikan',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        allClosed
                            ? 'Seluruh ${state.items.length} lot ikan pada sesi lelang ini telah ditutup (Terjual / Passed).'
                            : 'Tekan NEXT untuk menayangkan lot ikan berikutnya.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white60, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              );
            }


            final photoUrl = item.primaryPhotoUrl;
            final isClosed = item.isClosed;
            final isSold = item.isSold;


            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Box (Flexible height to avoid vertical overflow)
                Expanded(
                  flex: 5,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[900],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: photoUrl != null && photoUrl.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              photoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Center(
                                child: Icon(Icons.image, size: 48, color: Colors.grey),
                              ),
                            ),
                          )
                        : const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                                SizedBox(height: 4),
                                Text(
                                  'Foto belum di-upload',
                                  style: TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),

                // Closed Item Banner Warning
                if (isClosed) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSold
                          ? Colors.green[900]?.withValues(alpha: 0.8)
                          : Colors.red[900]?.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isSold ? Colors.greenAccent : Colors.redAccent,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isSold ? Icons.check_circle : Icons.cancel,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                isSold ? 'STATUS: TERJUAL (SOLD)' : 'STATUS: TIDAK LAKU (PASSED)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (isSold) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Pemenang: #${item.winnerName ?? item.currentBidderName ?? "-"} | Harga: ${currencyFormatter.format(item.soldPrice ?? item.currentPrice)}',
                            style: const TextStyle(color: Colors.white70, fontSize: 11),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],

                // Details Content (Scrollable to guarantee zero overflow)
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Code & Status Badge Row
                        Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Lot: ${item.code}',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: item.isLive
                                    ? Colors.green.withValues(alpha: 0.2)
                                    : (isSold
                                        ? Colors.green.withValues(alpha: 0.2)
                                        : Colors.red.withValues(alpha: 0.2)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: item.isLive
                                      ? Colors.green
                                      : (isSold ? Colors.green : Colors.red),
                                ),
                              ),
                              child: Text(
                                item.statusLabel,
                                style: TextStyle(
                                  color: item.isLive
                                      ? Colors.green
                                      : (isSold ? Colors.greenAccent : Colors.redAccent),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 4),
                        Text(
                          'Varietas: ${item.variety}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.lightBlueAccent),
                        ),
                        if (item.breeder != null && item.breeder!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Breeder: ${item.breeder}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: Colors.white70),
                          ),
                        ],
                        if (item.sizeCm != null && item.sizeCm!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Ukuran: ${item.sizeCm} cm',
                            style: const TextStyle(fontSize: 13, color: Colors.white70),
                          ),
                        ],

                        const Divider(height: 16),

                        Text(
                          'Harga Awal',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.grey, fontSize: 12),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            currencyFormatter.format(item.startingPrice),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(color: Colors.blue, fontWeight: FontWeight.bold),
                          ),
                        ),

                        const SizedBox(height: 6),
                        Text(
                          'Kelipatan Bid',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.grey, fontSize: 12),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.bidIncrement > 0
                                ? currencyFormatter.format(item.bidIncrement)
                                : 'Belum di-set admin',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: item.bidIncrement > 0
                                      ? Colors.greenAccent
                                      : Colors.orange,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }
}
