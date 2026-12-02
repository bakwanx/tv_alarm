import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared/shared.dart';

import '../../../../core/theme/tv_theme.dart';
import '../cubit/clock_cubit.dart';

String _title(UpcomingAlarm upcoming) {
  if (upcoming.alarm.id == WakelistProtocol.testAlarmId) return 'Wake-up test';
  return upcoming.isSnooze ? 'Snoozed until' : 'Next alarm';
}

class NextAlarmPill extends StatelessWidget {
  const NextAlarmPill({super.key, required this.upcoming});

  final UpcomingAlarm? upcoming;

  @override
  Widget build(BuildContext context) {
    final now = context.watch<ClockCubit>().state;
    final upcoming = this.upcoming;
    final text = upcoming == null
        ? 'No alarm scheduled'
        : '${_title(upcoming)}  '
              '${DateFormat('EEE HH:mm').format(upcoming.at)}  ·  '
              '${formatTimeUntil(upcoming.at, now)}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.tv(16),
        vertical: context.tv(9),
      ),
      decoration: BoxDecoration(
        color: TvColors.surfaceHigh.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(context.tv(30)),
        border: Border.all(color: TvColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            upcoming == null ? Icons.alarm_off_rounded : Icons.alarm_rounded,
            size: context.tv(18),
            color: upcoming == null ? TvColors.textMuted : TvColors.amber,
          ),
          SizedBox(width: context.tv(10)),
          Text(text, style: TextStyle(fontSize: context.tv(15))),
        ],
      ),
    );
  }
}
