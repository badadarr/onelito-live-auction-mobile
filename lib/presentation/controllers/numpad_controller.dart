import 'package:flutter_riverpod/flutter_riverpod.dart';

class NumpadController extends Notifier<int> {
  String _currentInput = '';

  @override
  int build() => 0;

  void onDigitPressed(String digit) {
    // Prevent starting with multiple zeros unless it's just '0'
    if (_currentInput == '0' && digit != '000') {
       _currentInput = digit;
    } else if (_currentInput == '0' && digit == '000') {
      // Do nothing
    } else {
      _currentInput += digit;
    }
    
    // Max length prevention (e.g. 15 digits)
    if (_currentInput.length > 15) {
      _currentInput = _currentInput.substring(0, 15);
    }
    _updateState();
  }

  void onShortcutK() {
    if (_currentInput.isEmpty) return;
    try {
      final value = int.parse(_currentInput);
      _currentInput = (value * 1000).toString();
      _updateState();
    } catch (e) {
      // handle error
    }
  }

  void onShortcutM() {
    if (_currentInput.isEmpty) return;
    try {
      final value = int.parse(_currentInput);
      _currentInput = (value * 1000000).toString();
      _updateState();
    } catch (e) {
      // handle error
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
