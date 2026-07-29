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
  final _paddleController = TextEditingController();
  final _paddleFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _paddleFocusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _paddleController.dispose();
    _paddleFocusNode.dispose();
    super.dispose();
  }

  void _handleDigitPressed(String digit) {
    if (_paddleFocusNode.hasFocus) {
      _paddleController.text += digit;
    } else {
      ref.read(numpadControllerProvider.notifier).onDigitPressed(digit);
    }
  }

  void _handleClearPressed() {
    if (_paddleFocusNode.hasFocus) {
      _paddleController.text = '';
    } else {
      ref.read(numpadControllerProvider.notifier).onClear();
    }
  }

  void _handleShortcut(String type) {
    if (_paddleFocusNode.hasFocus) return;
    if (type == 'k') ref.read(numpadControllerProvider.notifier).onShortcutK();
    if (type == 'M') ref.read(numpadControllerProvider.notifier).onShortcutM();
  }

  @override
  Widget build(BuildContext context) {
    final amount = ref.watch(numpadControllerProvider);
    final currencyFormatter =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    final isAmountFocused = !_paddleFocusNode.hasFocus;

    final state = ref.watch(auctionControllerProvider);
    final currentItem = state.value?.currentItem;
    final canBid = currentItem != null && currentItem.isLive && !currentItem.isClosed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // Paddle ID Input
            TextField(
              controller: _paddleController,
              focusNode: _paddleFocusNode,
              readOnly: true,
              showCursor: true,
              decoration: const InputDecoration(
                labelText: 'Paddle ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person, size: 20),
                isDense: true,
                contentPadding: EdgeInsets.all(10),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.blueAccent, width: 2.0),
                ),
              ),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 6),

            // Amount Display
            GestureDetector(
              onTap: () {
                _paddleFocusNode.unfocus();
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isAmountFocused ? Colors.blueAccent : Colors.grey,
                    width: isAmountFocused ? 2.0 : 1.0,
                  ),
                ),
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

                  return GridView.count(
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
                      _buildDigitBtn('000'),
                      _buildDigitBtn('0'),
                      _buildActionBtn('C', Colors.red, _handleClearPressed),
                      _buildActionBtn('k', Colors.orange, () => _handleShortcut('k')),
                      _buildActionBtn('M', Colors.purple, () => _handleShortcut('M')),
                      _buildActionBtn(
                        'BID',
                        canBid ? Colors.blue : Colors.grey,
                        canBid ? _placeBid : _handleClosedBidNotice,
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
      String label, Color color, VoidCallback onPressed) {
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
        child: Text(label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Future<void> _placeBid() async {
    final paddleId = _paddleController.text.trim();
    final amount = ref.read(numpadControllerProvider);

    if (paddleId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paddle ID wajib diisi!'),
          backgroundColor: Colors.red,
        ),
      );
      _paddleFocusNode.requestFocus();
      return;
    }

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
        _paddleFocusNode.unfocus();
        return;
      }

      final res = await ref
          .read(auctionControllerProvider.notifier)
          .placeBid(paddleId, amount);

      if (mounted) {
        if (res['success'] == true) {
          _paddleController.clear();
          ref.read(numpadControllerProvider.notifier).onClear();
          _paddleFocusNode.unfocus();
        } else {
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
