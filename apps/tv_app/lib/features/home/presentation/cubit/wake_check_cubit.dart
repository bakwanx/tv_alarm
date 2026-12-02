import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../alarm_engine/domain/usecases/ringing_usecases.dart';
import '../../domain/entities/wake_diagnostics.dart';
import '../../domain/usecases/device_setup_usecases.dart';

class WakeCheckState extends Equatable {
  const WakeCheckState({this.diagnostics, this.testAt, this.message});

  final WakeDiagnostics? diagnostics;

  /// When the scheduled wake-up test will ring.
  final DateTime? testAt;
  final String? message;

  @override
  List<Object?> get props => [diagnostics, testAt, message];
}

class WakeCheckCubit extends Cubit<WakeCheckState> {
  WakeCheckCubit({
    required GetWakeDiagnostics getWakeDiagnostics,
    required OpenWakePermissionSettings openWakePermissionSettings,
    required TriggerTestAlarm triggerTestAlarm,
  }) : _getWakeDiagnostics = getWakeDiagnostics,
       _openWakePermissionSettings = openWakePermissionSettings,
       _triggerTestAlarm = triggerTestAlarm,
       super(const WakeCheckState());

  static const testDelay = Duration(minutes: 2);

  final GetWakeDiagnostics _getWakeDiagnostics;
  final OpenWakePermissionSettings _openWakePermissionSettings;
  final TriggerTestAlarm _triggerTestAlarm;

  Future<void> refresh() async {
    final diagnostics = await _getWakeDiagnostics();
    if (!isClosed) {
      emit(WakeCheckState(diagnostics: diagnostics, testAt: state.testAt));
    }
  }

  Future<void> openOverlaySettings() async {
    final opened = await _openWakePermissionSettings();
    if (!opened && !isClosed) {
      emit(
        WakeCheckState(
          diagnostics: state.diagnostics,
          testAt: state.testAt,
          message:
              'This TV has no settings screen for it. Use the adb '
              'command shown below.',
        ),
      );
    }
  }

  void startWakeTest() {
    final UpcomingAlarm? scheduled = _triggerTestAlarm(delay: testDelay);
    emit(WakeCheckState(diagnostics: state.diagnostics, testAt: scheduled?.at));
  }
}
