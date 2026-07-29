import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyAsyncNotifier extends AsyncNotifier<int> {
  @override
  FutureOr<int> build() async => 0;

  void inc() {
    state = const AsyncData(1);
  }

}
