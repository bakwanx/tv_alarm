import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../core/widgets/tv_button.dart';
import '../../../pairing/presentation/pages/paired_devices_page.dart';
import '../../../pairing/presentation/pages/pairing_page.dart';
import '../cubit/home_cubit.dart';
import '../widgets/alarms_panel.dart';
import '../widgets/clock_display.dart';
import '../widgets/connection_chip.dart';
import '../widgets/next_alarm_pill.dart';
import '../widgets/setup_banner.dart';
import 'wake_check_page.dart';

/// Ambient clock that doubles as the alarm dashboard. Meant to be left open.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Re-check the permission when returning from the system settings.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<HomeCubit>().refreshPermissions(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: Padding(
          // Keep content inside the TV overscan-safe area.
          padding: EdgeInsets.symmetric(
            horizontal: context.tv(48),
            vertical: context.tv(28),
          ),
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandMark(),
                      const Spacer(),
                      ConnectionChip(pairedCount: state.pairedCount),
                    ],
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 6,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const ClockDisplay(),
                              SizedBox(height: context.tv(24)),
                              NextAlarmPill(upcoming: state.upcoming),
                            ],
                          ),
                        ),
                        SizedBox(width: context.tv(32)),
                        Expanded(
                          flex: 4,
                          child: AlarmsPanel(
                            alarms: state.alarms,
                            playlistCount: state.playlistCount,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!state.canWakeFromBackground) ...[
                    const SetupBanner(),
                    SizedBox(height: context.tv(14)),
                  ],
                  FocusTraversalGroup(
                    child: Row(
                      children: [
                        TvButton(
                          label: 'Pair phone',
                          icon: Icons.phonelink_lock_rounded,
                          autofocus: true,
                          onPressed: () =>
                              Navigator.of(context).push(PairingPage.route()),
                        ),
                        SizedBox(width: context.tv(12)),
                        TvButton(
                          label: 'Paired phones',
                          icon: Icons.devices_rounded,
                          onPressed: () => Navigator.of(
                            context,
                          ).push(PairedDevicesPage.route()),
                        ),
                        SizedBox(width: context.tv(12)),
                        TvButton(
                          label: 'Test alarm',
                          icon: Icons.play_circle_outline_rounded,
                          onPressed: context.read<HomeCubit>().testAlarm,
                        ),
                        SizedBox(width: context.tv(12)),
                        TvButton(
                          label: 'Wake-up check',
                          icon: Icons.power_settings_new_rounded,
                          onPressed: () =>
                              Navigator.of(context).push(WakeCheckPage.route()),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
