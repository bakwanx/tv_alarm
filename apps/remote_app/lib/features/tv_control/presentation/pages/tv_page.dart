import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../connection/domain/entities/tv_session.dart';
import '../../../connection/presentation/cubit/session_cubit.dart';
import '../cubit/tv_status_cubit.dart';

class TvPage extends StatelessWidget {
  const TvPage({super.key, required this.session});

  final TvSession session;

  Future<void> _confirmDisconnect(BuildContext context) async {
    final sessionCubit = context.read<SessionCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect from TV?'),
        content: Text(
          'This phone will be removed from ${session.tvName}. Your alarms '
          'and playlist stay on the TV.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true) await sessionCubit.disconnect();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: BlocBuilder<TvStatusCubit, TvStatusState>(
        builder: (context, state) {
          final cubit = context.read<TvStatusCubit>();
          final status = state.status;
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverAppBar.large(title: Text('TV')),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverList.list(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: Brand.sunriseGradient,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Icon(
                                  Icons.tv_rounded,
                                  color: Color(0xFF1A0E08),
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      session.tvName,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: state.online
                                                ? Brand.success
                                                : theme.colorScheme.error,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${state.online ? 'Online' : 'Offline'}'
                                          ' · ${session.address}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Column(
                          children: [
                            _InfoRow(
                              icon: Icons.alarm_rounded,
                              label: 'Next alarm',
                              value: status?.upcoming == null
                                  ? 'None'
                                  : DateFormat(
                                      'EEE d MMM, HH:mm',
                                    ).format(status!.upcoming!.at),
                            ),
                            _InfoRow(
                              icon: Icons.queue_music_rounded,
                              label: 'Playlist',
                              value: '${status?.playlistLength ?? 0} videos',
                            ),
                            _InfoRow(
                              icon: Icons.schedule_rounded,
                              label: 'TV clock',
                              value: status == null
                                  ? '—'
                                  : DateFormat(
                                      'HH:mm',
                                    ).format(status.serverTime),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (state.isRinging) ...[
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                          ),
                          onPressed: cubit.stop,
                          icon: const Icon(Icons.stop_rounded),
                          label: const Text('Stop ringing'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: cubit.snooze,
                          icon: const Icon(Icons.snooze_rounded),
                          label: const Text('Snooze 10 minutes'),
                        ),
                      ] else ...[
                        FilledButton.icon(
                          onPressed: state.online ? cubit.testAlarm : null,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Test alarm on TV'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: state.online ? cubit.wakeTest : null,
                          icon: const Icon(Icons.power_settings_new_rounded),
                          label: const Text('Wake-up test (rings in 2 min)'),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: Text(
                            'Start it, then turn the TV off with its remote. '
                            'If the TV does not turn itself back on, open '
                            '"Wake-up check" on the TV.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        onPressed: () => _confirmDisconnect(context),
                        icon: const Icon(Icons.link_off_rounded),
                        label: const Text('Disconnect from this TV'),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Wakelist Remote 1.0.1',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(label),
      trailing: Text(
        value,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
