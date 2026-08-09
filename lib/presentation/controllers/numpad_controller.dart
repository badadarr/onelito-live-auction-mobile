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
    
    // Max length prevention (e.g. 15 digits)
    if (_currentInput.length > 15) {
      _currentInput = _currentInput.substring(0, 15);
    }
    _updateState();
  }

  void onClear() {
    _currentInput = '';
    _updateState();
  }

  void _updateState() {
    if (_currentInput.isEmpty) {
      state = 0;
    } else {
      state = int.tryParse(_currentInput) ?? 0;
    }
  }
  
  // Custom setter for when user clicks quick increment buttons
  void setAmount(int amount) {
    _currentInput = amount.toString();
    _updateState();
  }
}

final numpadControllerProvider = NotifierProvider<NumpadController, int>(() {
  return NumpadController();
});
