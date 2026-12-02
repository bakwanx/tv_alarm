import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared/shared.dart';

import '../../../../core/theme/app_theme.dart';
import '../cubit/tv_status_cubit.dart';

/// Top-of-screen card: "ringing now" with controls, the next alarm, or an
/// offline hint.
class StatusHero extends StatelessWidget {
  const StatusHero({super.key, required this.tvName});

  final String tvName;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TvStatusCubit, TvStatusState>(
      builder: (context, state) {
        final child = switch (state) {
          TvStatusState(online: false) => _OfflineCard(tvName: tvName),
          TvStatusState(isRinging: true) => _RingingCard(
            label: state.status?.ringingLabel ?? 'Alarm',
            tvName: tvName,
          ),
          _ => _NextAlarmCard(upcoming: state.status?.upcoming, tvName: tvName),
        };
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
        );
      },
    );
  }
}

class _NextAlarmCard extends StatelessWidget {
  const _NextAlarmCard({required this.upcoming, required this.tvName});

  final UpcomingAlarm? upcoming;
  final String tvName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const ink = Color(0xFF1A0E08);
    final upcoming = this.upcoming;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: Brand.sunriseGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  switch (upcoming) {
                    null => 'NO ALARM SET',
                    UpcomingAlarm(:final alarm)
                        when alarm.id == WakelistProtocol.testAlarmId =>
                      'WAKE-UP TEST',
                    UpcomingAlarm(isSnooze: true) => 'SNOOZED UNTIL',
                    _ => 'NEXT ALARM',
                  },
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: ink.withValues(alpha: 0.7),
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  upcoming == null
                      ? 'Sleep in'
                      : DateFormat('EEE HH:mm').format(upcoming.at),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  upcoming == null
                      ? 'Add an alarm to wake up to your playlist'
                      : '${formatTimeUntil(upcoming.at, DateTime.now())} · $tvName',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: ink.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.wb_twilight_rounded,
            size: 52,
            color: ink.withValues(alpha: 0.85),
          ),
        ],
      ),
    );
  }
}

class _RingingCard extends StatelessWidget {
  const _RingingCard({required this.label, required this.tvName});

  final String label;
  final String tvName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<TvStatusCubit>();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_rounded,
                color: theme.colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$label is ringing on $tvName',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onErrorContainer,
                  ),
                  onPressed: cubit.snooze,
                  icon: const Icon(Icons.snooze_rounded),
                  label: const Text('Snooze'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  onPressed: cubit.stop,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('Stop'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.tvName});

  final String tvName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 10,
        ),
        leading: Icon(Icons.wifi_off_rounded, color: theme.colorScheme.error),
        title: Text('$tvName is offline'),
        subtitle: const Text(
          'Open Wakelist on the TV and check both devices use the same Wi-Fi.',
        ),
        trailing: IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: context.read<TvStatusCubit>().refresh,
        ),
      ),
    );
  }
}
