import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/tv_button.dart';
import '../../domain/entities/paired_device.dart';
import '../cubit/paired_devices_cubit.dart';

class PairedDevicesPage extends StatelessWidget {
  const PairedDevicesPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PairedDevicesPage());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PairedDevicesCubit>(),
      child: Scaffold(
        body: AmbientBackground(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tv(56),
              vertical: context.tv(40),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Paired phones',
                        style: TextStyle(
                          fontSize: context.tv(30),
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                    TvButton(
                      label: 'Back',
                      icon: Icons.arrow_back_rounded,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                SizedBox(height: context.tv(6)),
                Text(
                  'Removing a phone signs it out immediately. '
                  'It will need a new pairing code.',
                  style: TextStyle(
                    fontSize: context.tv(13),
                    color: TvColors.textSecondary,
                  ),
                ),
                SizedBox(height: context.tv(24)),
                const Expanded(child: _DeviceList()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PairedDevicesCubit, PairedDevicesState>(
      builder: (context, state) {
        if (state.loading) return const SizedBox.shrink();
        if (state.devices.isEmpty) {
          return Center(
            child: Text(
              'No phones paired yet.',
              style: TextStyle(
                fontSize: context.tv(16),
                color: TvColors.textMuted,
              ),
            ),
          );
        }
        return ListView.separated(
          itemCount: state.devices.length,
          separatorBuilder: (_, _) => SizedBox(height: context.tv(12)),
          itemBuilder: (context, index) =>
              _DeviceTile(device: state.devices[index], autofocus: index == 0),
        );
      },
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device, required this.autofocus});

  final PairedDevice device;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final format = DateFormat('d MMM yyyy, HH:mm');
    return GlassCard(
      padding: EdgeInsets.symmetric(
        horizontal: context.tv(20),
        vertical: context.tv(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.smartphone_rounded,
            color: TvColors.amber,
            size: context.tv(26),
          ),
          SizedBox(width: context.tv(16)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: TextStyle(fontSize: context.tv(17))),
                Text(
                  'Paired ${format.format(device.pairedAt)}  ·  '
                  'last active ${format.format(device.lastSeenAt)}',
                  style: TextStyle(
                    fontSize: context.tv(12),
                    color: TvColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TvButton(
            label: 'Remove',
            icon: Icons.link_off_rounded,
            destructive: true,
            autofocus: autofocus,
            onPressed: () =>
                context.read<PairedDevicesCubit>().revoke(device.id),
          ),
        ],
      ),
    );
  }
}
