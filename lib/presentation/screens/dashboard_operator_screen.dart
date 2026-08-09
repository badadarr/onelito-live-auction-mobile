import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../controllers/auction_controller.dart';
import 'widgets/connection_status.dart';
import 'widgets/info_panel.dart';
import 'widgets/manual_numpad.dart';
import 'widgets/quick_increment_pad.dart';

class DashboardOperatorScreen extends ConsumerStatefulWidget {
  const DashboardOperatorScreen({super.key});

  @override
  ConsumerState<DashboardOperatorScreen> createState() =>
      _DashboardOperatorScreenState();
}

class _DashboardOperatorScreenState
    extends ConsumerState<DashboardOperatorScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(auctionControllerProvider.notifier).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auctionState = ref.watch(auctionControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: auctionState.maybeWhen(
          data: (state) => Text(
            state.eventName.isNotEmpty
                ? state.eventName
                : 'Onelito Koi Live Auction Operator Console',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          orElse: () => const Text(
            'Onelito Koi Live Auction Operator Console',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: ConnectionStatusWidget(),
          ),
        ],
      ),
      body: auctionState.when(
        data: (state) {
          if (state.eventStatus == 'waiting' || state.eventId == 0) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.hourglass_empty,
                      size: 72,
                      color: Colors.amberAccent,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Belum Ada Sesi Lelang Berjalan',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Menunggu Admin Web menekan "Mulai Lelang". Tampilan lelang akan terbuka otomatis begitu tayangan dimulai.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: Colors.white60),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () {
                        ref
                            .read(auctionControllerProvider.notifier)
                            .refreshEvent();
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Cek Ulang Status'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Responsive Layout (Adapts to Landscape and Portrait/Narrow screens)
          return LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 750;

              if (isNarrow) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: const [
                      SizedBox(height: 380, child: InfoPanelWidget()),
                      SizedBox(height: 12),
                      SizedBox(height: 420, child: QuickIncrementPadWidget()),
                      SizedBox(height: 12),
                      SizedBox(height: 400, child: ManualNumpadWidget()),
                    ],
                  ),
                );
              }

              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Column (Info Panel)
                    Expanded(flex: 25, child: InfoPanelWidget()),
                    SizedBox(width: 12),
                    // Center Column (Quick Increments & Feed)
                    Expanded(flex: 45, child: QuickIncrementPadWidget()),
                    SizedBox(width: 12),
                    // Right Column (Manual Numpad)
                    Expanded(flex: 30, child: ManualNumpadWidget()),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(
                'Gagal memuat lelang: $err',
                style: const TextStyle(color: Colors.redAccent),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.read(auctionControllerProvider.notifier).refreshEvent();
                },
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final auctionState = ref.watch(auctionControllerProvider);
    final currencyFormatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );

    return auctionState.maybeWhen(
      data: (state) {
        if (state.eventStatus == 'waiting' || state.eventId == 0) {
          return const SizedBox.shrink();
        }

        final currentItem = state.currentItem;
        final prevItem = state.prevItem;
        final nextItem = state.nextItem;
        final isEventLive = state.isEventLive;
        final canPerformAction =
            isEventLive &&
            currentItem != null &&
            currentItem.isLive &&
            !currentItem.isClosed;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).appBarTheme.backgroundColor,
            border: const Border(top: BorderSide(color: Colors.white10)),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth - 32,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // LEFT SIDE: Item Navigation (PREV, Counter, NEXT)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueGrey[700],
                                foregroundColor: Colors.white,
                                minimumSize: const Size(95, 52),
                                disabledBackgroundColor: Colors.blueGrey[900],
                              ),
                              onPressed: (!isEventLive || prevItem == null)
                                  ? null
                                  : () => ref
                                        .read(
                                          auctionControllerProvider.notifier,
                                        )
                                        .triggerItem(prevItem.id),
                              icon: const Icon(Icons.arrow_back, size: 18),
                              label: const Text(
                                'PREV',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (state.items.isNotEmpty)
                              Builder(
                                builder: (context) {
                                  final currentIndex = state.items.indexWhere(
                                    (i) => i.id == state.currentItemId,
                                  );
                                  final counterText = currentIndex >= 0
                                      ? '${currentIndex + 1} / ${state.items.length}'
                                      : (state.items.every((i) => i.isClosed)
                                            ? '${state.items.length} / ${state.items.length}'
                                            : '- / ${state.items.length}');
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: Text(
                                      counterText,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blueGrey[700],
                                foregroundColor: Colors.white,
                                minimumSize: const Size(95, 52),
                                disabledBackgroundColor: Colors.blueGrey[900],
                              ),
                              onPressed: (!isEventLive || nextItem == null)
                                  ? null
                                  : () => ref
                                        .read(
                                          auctionControllerProvider.notifier,
                                        )
                                        .triggerItem(nextItem.id),
                              icon: const Icon(Icons.arrow_forward, size: 18),
                              label: const Text(
                                'NEXT',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // RIGHT SIDE: Action Buttons (UNDO, PASSED, STOP / SOLD / SAH)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // UNDO Button
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange[800],
                                foregroundColor: Colors.white,
                                minimumSize: const Size(95, 52),
                                disabledBackgroundColor: Colors.grey[900],
                              ),
                              onPressed: !canPerformAction
                                  ? null
                                  : () async {
                                      final res = await ref
                                          .read(
                                            auctionControllerProvider.notifier,
                                          )
                                          .undoLastBid();
                                      if (context.mounted &&
                                          res['success'] != true) {
                                        final msg =
                                            res['error']?['message']
                                                ?.toString() ??
                                            res['message']?.toString() ??
                                            'Gagal undo bid.';
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(msg),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                              child: const Text(
                                'UNDO',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // PASSED Button
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red[800],
                                foregroundColor: Colors.white,
                                minimumSize: const Size(100, 52),
                                disabledBackgroundColor: Colors.grey[900],
                              ),
                              onPressed: !canPerformAction
                                  ? null
                                  : () => _confirmAndCloseItem(
                                      context: context,
                                      status: 'passed',
                                      title: 'Konfirmasi Tidak Laku (PASSED)',
                                      itemCode: currentItem.code,
                                    ),
                              child: const Text(
                                'PASSED',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // STOP / SOLD / SAH Button (Extra wide prominent action button)
                            SizedBox(
                              width: 480,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green[700],
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(450, 58),
                                  disabledBackgroundColor: Colors.grey[900],
                                ),
                                onPressed: !canPerformAction
                                    ? null
                                    : () {
                                        final currentBidder =
                                            (currentItem.currentBidderName !=
                                                    null &&
                                                currentItem
                                                    .currentBidderName!
                                                    .isNotEmpty)
                                            ? currentItem.currentBidderName
                                            : '';
                                        final finalPrice =
                                            currentItem.currentPrice;

                                        // ONELITO-68 & ONELITO-71: Input Winner ID when clicking STOP / SOLD
                                        _confirmAndCloseItem(
                                          context: context,
                                          status: 'sold',
                                          title: 'KONFIRMASI SAH / SOLD',
                                          itemCode: currentItem.code,
                                          winnerName: currentBidder,
                                          soldPrice: finalPrice,
                                          priceFormatted: currencyFormatter
                                              .format(finalPrice),
                                        );
                                      },

                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'STOP / SOLD / SAH',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  // ONELITO-68 & ONELITO-71: Confirmation dialog with Winner ID input on STOP / SOLD
  void _confirmAndCloseItem({
    required BuildContext context,
    required String status, // 'sold' or 'passed'
    required String title,
    required String itemCode,
    String? winnerName,
    int? soldPrice,
    String? priceFormatted,
  }) {
    final winnerIdController = TextEditingController(text: winnerName ?? '');
    String? errorMessage;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submitForm() async {
              final finalWinner = winnerIdController.text.trim();

              if (status == 'sold' && finalWinner.isEmpty) {
                setDialogState(() {
                  errorMessage = 'Paddle ID / Nomor Pemenang wajib diisi!';
                });
                return;
              }

              Navigator.of(dialogCtx).pop();

              final res = await ref
                  .read(auctionControllerProvider.notifier)
                  .closeItem(
                    status: status,
                    winnerName: status == 'sold' ? finalWinner : null,
                    soldPrice: soldPrice,
                  );

              if (context.mounted && res['success'] != true) {
                final msg =
                    res['error']?['message']?.toString() ??
                    res['message']?.toString() ??
                    'Gagal menutup item.';
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(msg),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }

            return AlertDialog(
              scrollable: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lot Ikan: $itemCode',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                    if (status == 'sold') ...[
                      const SizedBox(height: 8),
                      Text(
                        'Harga Sah: ${priceFormatted ?? "-"}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.greenAccent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: winnerIdController,
                        autofocus: true,
                        keyboardType: TextInputType.text,
                        decoration: InputDecoration(
                          labelText: 'ID Pemenang',
                          hintText: 'Masukkan ID Pemenang / Paddle ID',
                          errorText: errorMessage,
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.person),
                        ),
                        onChanged: (_) {
                          if (errorMessage != null) {
                            setDialogState(() {
                              errorMessage = null;
                            });
                          }
                        },
                        onSubmitted: (_) => submitForm(),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Ikan ini akan ditandai TIDAK LAKU (PASSED) dan ditutup.',
                        style: TextStyle(color: Colors.redAccent, fontSize: 15),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text(
                    'BATAL',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: status == 'sold'
                        ? Colors.green[700]
                        : Colors.red[700],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: submitForm,
                  child: const Text(
                    'YA, KONFIRMASI',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
