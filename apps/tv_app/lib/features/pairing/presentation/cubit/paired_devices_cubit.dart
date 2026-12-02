import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/paired_device.dart';
import '../../domain/usecases/paired_devices.dart';

class PairedDevicesState extends Equatable {
  const PairedDevicesState({this.devices = const [], this.loading = true});

  final List<PairedDevice> devices;
  final bool loading;

  @override
  List<Object?> get props => [devices, loading];
}

class PairedDevicesCubit extends Cubit<PairedDevicesState> {
  PairedDevicesCubit({
    required WatchPairedDevices watchPairedDevices,
    required RevokeDevice revokeDevice,
  }) : _revokeDevice = revokeDevice,
       super(const PairedDevicesState()) {
    _subscription = watchPairedDevices().listen(
      (devices) => emit(PairedDevicesState(devices: devices, loading: false)),
    );
  }

  final RevokeDevice _revokeDevice;
  late final StreamSubscription<List<PairedDevice>> _subscription;

  Future<void> revoke(String deviceId) => _revokeDevice(deviceId);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
