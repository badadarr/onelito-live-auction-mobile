import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../controllers/auction_controller.dart';
import '../../controllers/numpad_controller.dart';

class ManualNumpadWidget extends ConsumerStatefulWidget {
  const ManualNumpadWidget({super.key});

  @override
  ConsumerState<ManualNumpadWidget> createState() => _ManualNumpadWidgetState();
}

class _ManualNumpadWidgetState extends ConsumerState<ManualNumpadWidget> {
  void _handleDigitPressed(String digit) {
    ref.read(numpadControllerProvider.notifier).onDigitPressed(digit);
  }

  void _handleClearPressed() {
    ref.read(numpadControllerProvider.notifier).onClear();
  }

  void _handleBackspacePressed() {
    ref.read(numpadControllerProvider.notifier).onBackspace();
  }

  @override
  Widget build(BuildContext context) {
    final amount = ref.watch(numpadControllerProvider);
    final currencyFormatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    final state = ref.watch(auctionControllerProvider);
    final currentItem = state.value?.currentItem;
    final canBid = currentItem != null && currentItem.isLive && !currentItem.isClosed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // Amount Display with x1.000 Ribbon
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.blueAccent,
                  width: 2.0,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: Colors.blueAccent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Text(
                      'x1.000',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        currencyFormatter.format(amount),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                            fontSize: 22,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            color: Colors.greenAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // Numpad Grid (Responsive with LayoutBuilder)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final gridWidth = constraints.maxWidth;
                  final gridHeight = constraints.maxHeight;
                  final cellWidth = (gridWidth - 12) / 3;
                  final cellHeight = (gridHeight - 24) / 5;
                  final aspectRatio = (cellWidth > 0 && cellHeight > 0)
                      ? cellWidth / cellHeight
                      : 1.5;

                  return Column(
                    children: [
                      GridView.count(
                        shrinkWrap: true,
                        crossAxisCount: 3,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: aspectRatio,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildDigitBtn('1'),
                          _buildDigitBtn('2'),
                          _buildDigitBtn('3'),
                          _buildDigitBtn('4'),
                          _buildDigitBtn('5'),
                          _buildDigitBtn('6'),
                          _buildDigitBtn('7'),
                          _buildDigitBtn('8'),
                          _buildDigitBtn('9'),
                          _buildDigitBtn('0'),
                          _buildDigitBtn('00'),
                          _buildDigitBtn('000'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: cellHeight > 0 ? cellHeight : 45,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: _buildActionBtn(
                                'C',
                                Colors.red,
                                _handleClearPressed,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 1,
                              child: _buildActionBtn(
                                const Icon(Icons.backspace_outlined, size: 20),
                                Colors.amber[800] ?? Colors.amber,
                                _handleBackspacePressed,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 2,
                              child: _buildActionBtn(
                                'BID',
                                canBid ? Colors.blue : Colors.grey,
                                canBid ? _placeBid : _handleClosedBidNotice,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleClosedBidNotice() {
    final currentState = ref.read(auctionControllerProvider).value;
    final currentItem = currentState?.currentItem;
    final label = currentItem?.statusLabel ?? 'Tutup';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Ikan ini telah selesai ($label). Tidak dapat memasukkan bid baru.',
        ),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Widget _buildDigitBtn(String digit) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[800],
        foregroundColor: Colors.white,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      onPressed: () => _handleDigitPressed(digit),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(digit,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildActionBtn(
      dynamic content, Color color, VoidCallback onPressed) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color is MaterialColor ? color[700] : color,
        foregroundColor: Colors.white,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: content is Widget
            ? content
            : Text(
                content.toString(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Future<void> _placeBid() async {
    final amount = ref.read(numpadControllerProvider);

    final currentState = ref.read(auctionControllerProvider).value;
    final currentItem = currentState?.currentItem;
    if (currentItem != null) {
      if (currentItem.isClosed || !currentItem.isLive) {
        _handleClosedBidNotice();
        return;
      }

      if (amount <= currentItem.currentPrice) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Bid (Rp $amount) harus lebih tinggi dari harga saat ini (Rp ${currentItem.currentPrice})!',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final res = await ref
          .read(auctionControllerProvider.notifier)
          .placeBid('', amount);

      if (mounted) {
        ref.read(numpadControllerProvider.notifier).onClear();
        if (res['success'] != true) {
          final errMessage = res['error']?['message']?.toString() ??
              res['message']?.toString() ??
              'Gagal memasukkan bid.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errMessage),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    }
  }
}
