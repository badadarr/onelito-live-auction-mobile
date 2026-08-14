import 'package:flutter_riverpod/flutter_riverpod.dart';

class NumpadController extends Notifier<int> {
  String _currentInput = '';

  @override
  int build() => 0;

  void onDigitPressed(String digit) {
    if (_currentInput.isEmpty || int.tryParse(_currentInput) == 0) {
      if (digit == '0' || digit == '00' || digit == '000') {
        return;
      } else {
        _currentInput = digit;
      }
    } else {
      _currentInput += digit;
    }
    
    // Max length prevention (e.g. 12 raw digits = 15 digits total)
    if (_currentInput.length > 12) {
      _currentInput = _currentInput.substring(0, 12);
    }
    _updateState();
  }

  void onBackspace() {
    if (_currentInput.isNotEmpty) {
      _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      _updateState();
    }
  }

  void onClear() {
    _currentInput = '';
    _updateState();
  }

  void _updateState() {
    if (_currentInput.isEmpty) {
      state = 0;
    } else {
      final raw = int.tryParse(_currentInput) ?? 0;
      // Fixed ribuan paten: raw input is multiplied by 1000
      state = raw * 1000;
    }
  }
  
  // Custom setter for when user clicks quick increment buttons or external direct amount
  void setAmount(int amount) {
    if (amount <= 0) {
      _currentInput = '';
      state = 0;
    } else {
      final raw = amount ~/ 1000;
      _currentInput = raw > 0 ? raw.toString() : '';
      state = raw * 1000;
    }
  }
}

final numpadControllerProvider = NotifierProvider<NumpadController, int>(() {
  return NumpadController();
});
