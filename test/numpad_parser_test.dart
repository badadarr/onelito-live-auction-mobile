import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_auction_mobile/presentation/controllers/numpad_controller.dart';

void main() {
  late ProviderContainer container;
  late NumpadController controller;

  setUp(() {
    container = ProviderContainer();
    controller = container.read(numpadControllerProvider.notifier);
  });

  tearDown(() {
    container.dispose();
  });

  test('Initial state is 0', () {
    expect(container.read(numpadControllerProvider), 0);
  });

  test('Digit input works correctly', () {
    controller.onDigitPressed('2');
    expect(container.read(numpadControllerProvider), 2);
    
    controller.onDigitPressed('5');
    expect(container.read(numpadControllerProvider), 25);
  });

  test('Shortcut M multiplies by 1,000,000', () {
    controller.onDigitPressed('2');
    controller.onDigitPressed('5');
    controller.onShortcutM();
    expect(container.read(numpadControllerProvider), 25000000);
  });
  
  test('Shortcut k multiplies by 1,000', () {
    controller.onDigitPressed('5');
    controller.onDigitPressed('0');
    controller.onDigitPressed('0');
    controller.onShortcutK();
    expect(container.read(numpadControllerProvider), 500000);
  });

  test('000 button appends three zeros', () {
    controller.onDigitPressed('1');
    controller.onDigitPressed('000');
    expect(container.read(numpadControllerProvider), 1000);
  });

  test('Clear resets to 0', () {
    controller.onDigitPressed('5');
    controller.onClear();
    expect(container.read(numpadControllerProvider), 0);
  });
}
