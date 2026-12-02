import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/snackbars.dart';
import '../cubit/alarm_editor_cubit.dart';
import '../widgets/weekday_picker.dart';

/// Create or edit an alarm. Pops `true` when something changed.
class AlarmEditorPage extends StatelessWidget {
  const AlarmEditorPage({super.key, this.alarm});

  final Alarm? alarm;

  static Route<bool> route({Alarm? alarm}) => MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => AlarmEditorPage(alarm: alarm),
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          AlarmEditorCubit(saveAlarm: sl(), deleteAlarm: sl(), initial: alarm),
      child: const _EditorView(),
    );
  }
}

class _EditorView extends StatefulWidget {
  const _EditorView();

  @override
  State<_EditorView> createState() => _EditorViewState();
}

class _EditorViewState extends State<_EditorView> {
  late final TextEditingController _label = TextEditingController(
    text: context.read<AlarmEditorCubit>().state.alarm.label,
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final cubit = context.read<AlarmEditorCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete alarm?'),
        content: const Text('It will be removed from your TV.'),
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
    if (confirmed == true) await cubit.delete();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<AlarmEditorCubit, AlarmEditorState>(
      listenWhen: (a, b) => a.status != b.status || a.error != b.error,
      listener: (context, state) {
        if (state.status == EditorStatus.saved ||
            state.status == EditorStatus.deleted) {
          Navigator.of(context).pop(true);
        } else if (state.error != null) {
          context.showMessage(state.error!);
        }
      },
      builder: (context, state) {
        final cubit = context.read<AlarmEditorCubit>();
        final alarm = state.alarm;
        final now = DateTime.now();
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(false),
            ),
            title: Text(state.isNew ? 'New alarm' : 'Edit alarm'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(88, 40),
                  ),
                  onPressed: state.busy ? null : cubit.save,
                  child: state.busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                'Rings ${formatTimeUntil(alarm.nextOccurrence(now), now)}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: theme.brightness,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        fontSize: 30,
                        fontFeatures: tabularFigures,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.time,
                    use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                    initialDateTime: DateTime(
                      2000,
                      1,
                      1,
                      alarm.hour,
                      alarm.minute,
                    ),
                    onDateTimeChanged: (value) =>
                        cubit.setTime(value.hour, value.minute),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _Section(
                title: 'Repeat',
                trailing: alarm.repeatLabel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    WeekdayPicker(
                      selected: alarm.days,
                      onToggle: cubit.toggleDay,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Preset('Once', const {}, alarm.days, cubit.setDays),
                        _Preset(
                          'Weekdays',
                          Weekday.workdays,
                          alarm.days,
                          cubit.setDays,
                        ),
                        _Preset(
                          'Weekends',
                          Weekday.weekend,
                          alarm.days,
                          cubit.setDays,
                        ),
                        _Preset(
                          'Every day',
                          Weekday.everyDay,
                          alarm.days,
                          cubit.setDays,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Label',
                child: TextField(
                  controller: _label,
                  maxLength: Alarm.maxLabelLength,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: cubit.setLabel,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Morning run',
                    counterText: '',
                    prefixIcon: Icon(Icons.label_outline_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Plays',
                child: Row(
                  children: [
                    Icon(
                      Icons.queue_music_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your wake-up playlist, in order, until you stop it '
                        'on the TV or from this phone.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!state.isNew) ...[
                const SizedBox(height: 28),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: state.busy ? null : _confirmDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete alarm'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.trailing});

  final String title;
  final String? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _Preset extends StatelessWidget {
  const _Preset(this.label, this.days, this.current, this.onSelected);

  final String label;
  final Set<Weekday> days;
  final Set<Weekday> current;
  final ValueChanged<Set<Weekday>> onSelected;

  @override
  Widget build(BuildContext context) {
    final selected = current.length == days.length && current.containsAll(days);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(days),
    );
  }
}
