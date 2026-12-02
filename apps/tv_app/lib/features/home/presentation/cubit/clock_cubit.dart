import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Emits the current time once per second, aligned to the second boundary.
class ClockCubit extends Cubit<DateTime> {
  ClockCubit() : super(DateTime.now()) {
    _scheduleTick();
  }

  Timer? _timer;

  void _scheduleTick() {
    final now = DateTime.now();
    final untilNextSecond = Duration(milliseconds: 1000 - now.millisecond);
    _timer = Timer(untilNextSecond, () {
      if (isClosed) return;
      emit(DateTime.now());
      _scheduleTick();
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
