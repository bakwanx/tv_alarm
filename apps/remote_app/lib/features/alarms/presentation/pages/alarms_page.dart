import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/snackbars.dart';
import '../../../connection/presentation/cubit/session_cubit.dart';
import '../../../tv_control/presentation/cubit/tv_status_cubit.dart';
import '../../../tv_control/presentation/widgets/status_hero.dart';
import '../cubit/alarms_cubit.dart';
import '../widgets/alarm_card.dart';
import 'alarm_editor_page.dart';

class AlarmsPage extends StatelessWidget {
  const AlarmsPage({super.key});

  Future<void> _openEditor(BuildContext context, {Alarm? alarm}) async {
    final alarms = context.read<AlarmsCubit>();
    final status = context.read<TvStatusCubit>();
    final changed = await Navigator.of(
      context,
    ).push(AlarmEditorPage.route(alarm: alarm));
    if (changed == true) {
      await alarms.load();
      await status.refresh();
    }
  }

  Future<void> _refresh(BuildContext context) => Future.wait([
    context.read<AlarmsCubit>().load(),
    context.read<TvStatusCubit>().refresh(),
  ]);

  @override
  Widget build(BuildContext context) {
    final session = context.select(
      (SessionCubit c) => switch (c.state) {
        SessionConnected(:final session) => session,
        _ => null,
      },
    );
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('New alarm'),
      ),
      body: BlocConsumer<AlarmsCubit, AlarmsState>(
        listenWhen: (a, b) => b.message != null && a.message != b.message,
        listener: (context, state) => context.showMessage(state.message!),
        builder: (context, state) {
          return RefreshIndicator(
            onRefresh: () => _refresh(context),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                const SliverAppBar.large(title: Text('Alarms')),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: StatusHero(tvName: session?.tvName ?? 'TV'),
                  ),
                ),
                ...switch (state.status) {
                  AlarmsStatus.loading => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ],
                  AlarmsStatus.failure => [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: MessageView(
                        icon: Icons.cloud_off_rounded,
                        title: 'Could not load alarms',
                        message: state.failure?.message,
                        action: FilledButton.tonal(
                          onPressed: context.read<AlarmsCubit>().load,
                          child: const Text('Try again'),
                        ),
                      ),
                    ),
                  ],
                  AlarmsStatus.ready when state.alarms.isEmpty => [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: MessageView(
                        icon: Icons.alarm_add_rounded,
                        title: 'No alarms yet',
                        message:
                            'Create one and your TV will wake you up with '
                            'your playlist.',
                      ),
                    ),
                  ],
                  AlarmsStatus.ready => [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverList.separated(
                        itemCount: state.alarms.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final alarm = state.alarms[index];
                          return Dismissible(
                            key: ValueKey(alarm.id),
                            direction: DismissDirection.endToStart,
                            background: const _DeleteBackground(),
                            confirmDismiss: (_) => _confirmDelete(context),
                            onDismissed: (_) =>
                                context.read<AlarmsCubit>().delete(alarm),
                            child: AlarmCard(
                              alarm: alarm,
                              onTap: () => _openEditor(context, alarm: alarm),
                              onToggle: (enabled) async {
                                await context.read<AlarmsCubit>().setEnabled(
                                  alarm,
                                  enabled,
                                );
                                if (context.mounted) {
                                  await context.read<TvStatusCubit>().refresh();
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                },
              ],
            ),
          );
        },
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Delete alarm?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 28),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Icon(Icons.delete_outline_rounded, color: scheme.onErrorContainer),
    );
  }
}
