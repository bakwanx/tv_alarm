import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/tv_button.dart';
import '../cubit/wake_check_cubit.dart';

/// Explains and tests waking the TV from standby.
class WakeCheckPage extends StatefulWidget {
  const WakeCheckPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const WakeCheckPage());

  @override
  State<WakeCheckPage> createState() => _WakeCheckPageState();
}

class _WakeCheckPageState extends State<WakeCheckPage> {
  late final WakeCheckCubit _cubit = sl<WakeCheckCubit>()..refresh();
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: _cubit.refresh,
  );

  @override
  void dispose() {
    _lifecycle.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        body: AmbientBackground(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tv(56),
              vertical: context.tv(32),
            ),
            child: BlocConsumer<WakeCheckCubit, WakeCheckState>(
              listenWhen: (a, b) => b.message != null && a.message != b.message,
              listener: (context, state) => ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message!))),
              builder: (context, state) {
                final d = state.diagnostics;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: ListView(
                        children: [
                          Text(
                            'Wake-up check',
                            style: TextStyle(
                              fontSize: context.tv(30),
                              fontWeight: FontWeight.w300,
                            ),
                          ),
                          SizedBox(height: context.tv(4)),
                          Text(
                            d == null
                                ? 'Checking…'
                                : '${d.device} · Android API ${d.sdkInt}',
                            style: TextStyle(
                              fontSize: context.tv(13),
                              color: TvColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: context.tv(20)),
                          if (d != null) ...[
                            _Check(
                              ok: d.overlay,
                              title: 'Display over other apps',
                              detail: d.overlay
                                  ? 'Wakelist can open itself when an alarm rings.'
                                  : 'Needed to open the alarm while the TV is off '
                                        'or another app is open.',
                              fix:
                                  'adb shell appops set app.wakelist.tv '
                                  'SYSTEM_ALERT_WINDOW allow',
                            ),
                            _Check(
                              ok: d.notifications,
                              title: 'Alarm notification (backup)',
                              detail: d.notifications
                                  ? 'Second way to show the alarm is ready.'
                                  : 'Backup way to show the alarm is blocked.',
                              fix:
                                  'adb shell pm grant app.wakelist.tv '
                                  'android.permission.POST_NOTIFICATIONS',
                            ),
                            _Check(
                              ok: d.exactAlarms,
                              title: 'Exact alarms',
                              detail: d.exactAlarms
                                  ? 'Alarms ring on the exact minute.'
                                  : 'Alarms may be late. Allow "Alarms & '
                                        'reminders" for Wakelist.',
                            ),
                            _Check(
                              ok: !d.lowPowerStandbyBlocks,
                              title: 'Standby power mode',
                              detail: d.lowPowerStandbyBlocks
                                  ? 'Low Power Standby is on: apps cannot wake '
                                        'the TV or use the internet in standby. '
                                        'Turn it off in Settings › System › '
                                        'Power & energy (name varies by brand).'
                                  : 'Standby does not block Wakelist.',
                            ),
                            const _Check(
                              ok: null,
                              title: 'TV hardware',
                              detail:
                                  'Use "Off" from the remote, not the wall '
                                  'switch. Enable Quick start / Instant on. On '
                                  'a streaming box (Chromecast, Mi Box…) enable '
                                  'HDMI-CEC on the box and the TV so it can '
                                  'switch the TV on.',
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: context.tv(32)),
                    Expanded(flex: 4, child: _TestPanel(state: state)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _TestPanel extends StatelessWidget {
  const _TestPanel({required this.state});

  final WakeCheckState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<WakeCheckCubit>();
    final testAt = state.testAt;
    final overlayMissing = state.diagnostics?.overlay == false;
    return GlassCard(
      padding: EdgeInsets.all(context.tv(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.power_settings_new_rounded,
            color: TvColors.amber,
            size: context.tv(30),
          ),
          SizedBox(height: context.tv(12)),
          Text(
            'Test with the TV off',
            style: TextStyle(
              fontSize: context.tv(18),
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: context.tv(8)),
          Text(
            testAt == null
                ? 'Start the test, then turn the TV off with the remote. '
                      'It should turn itself back on and play your playlist '
                      'in 2 minutes.'
                : 'Now turn the TV off with the remote. It should wake up '
                      'at ${DateFormat('HH:mm:ss').format(testAt)}.',
            style: TextStyle(
              fontSize: context.tv(13),
              color: TvColors.textSecondary,
              height: 1.4,
            ),
          ),
          SizedBox(height: context.tv(20)),
          TvButton(
            label: testAt == null ? 'Start 2-minute test' : 'Restart test',
            icon: Icons.timer_outlined,
            autofocus: true,
            onPressed: cubit.startWakeTest,
          ),
          if (overlayMissing) ...[
            SizedBox(height: context.tv(12)),
            TvButton(
              label: 'Open overlay settings',
              icon: Icons.layers_rounded,
              onPressed: cubit.openOverlaySettings,
            ),
          ],
          SizedBox(height: context.tv(12)),
          TvButton(
            label: 'Back',
            icon: Icons.arrow_back_rounded,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({
    required this.ok,
    required this.title,
    required this.detail,
    this.fix,
  });

  /// null = informational.
  final bool? ok;
  final String title;
  final String detail;
  final String? fix;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (ok) {
      true => (Icons.check_circle_rounded, TvColors.success),
      false => (Icons.error_rounded, TvColors.danger),
      null => (Icons.info_outline_rounded, TvColors.textSecondary),
    };
    return Padding(
      padding: EdgeInsets.only(bottom: context.tv(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: context.tv(20)),
          SizedBox(width: context.tv(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: context.tv(15),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: context.tv(2)),
                Text(
                  detail,
                  style: TextStyle(
                    fontSize: context.tv(12.5),
                    color: TvColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                if (ok == false && fix != null) ...[
                  SizedBox(height: context.tv(4)),
                  Text(
                    fix!,
                    style: TextStyle(
                      fontSize: context.tv(11.5),
                      color: TvColors.amber,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
