import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/glass_card.dart';

/// Read-only overview of alarms; editing happens on the phone.
class AlarmsPanel extends StatelessWidget {
  const AlarmsPanel({
    super.key,
    required this.alarms,
    required this.playlistCount,
  });

  static const _maxVisible = 5;

  final List<Alarm> alarms;
  final int playlistCount;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sorted = [...alarms]
      ..sort((a, b) {
        if (a.enabled != b.enabled) return a.enabled ? -1 : 1;
        return a.nextOccurrence(now).compareTo(b.nextOccurrence(now));
      });

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _Header(
            icon: Icons.alarm_rounded,
            title: 'Alarms',
            trailing: '${alarms.where((a) => a.enabled).length} active',
          ),
          SizedBox(height: context.tv(12)),
          if (sorted.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: context.tv(8)),
              child: Text(
                'No alarms yet. Add one from the Wakelist Remote app.',
                style: TextStyle(
                  fontSize: context.tv(13),
                  color: TvColors.textMuted,
                ),
              ),
            )
          else
            for (final alarm in sorted.take(_maxVisible)) _AlarmRow(alarm),
          if (sorted.length > _maxVisible)
            Text(
              '+ ${sorted.length - _maxVisible} more',
              style: TextStyle(
                fontSize: context.tv(12),
                color: TvColors.textMuted,
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: context.tv(14)),
            child: const Divider(height: 1, color: TvColors.outline),
          ),
          _Header(
            icon: Icons.queue_music_rounded,
            title: 'Wake-up playlist',
            trailing:
                '$playlistCount ${playlistCount == 1 ? 'video' : 'videos'}',
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.title,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: context.tv(18), color: TvColors.amber),
        SizedBox(width: context.tv(10)),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: context.tv(15),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          trailing,
          style: TextStyle(
            fontSize: context.tv(13),
            color: TvColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _AlarmRow extends StatelessWidget {
  const _AlarmRow(this.alarm);

  final Alarm alarm;

  @override
  Widget build(BuildContext context) {
    final color = alarm.enabled ? TvColors.textPrimary : TvColors.textMuted;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.tv(5)),
      child: Row(
        children: [
          SizedBox(
            width: context.tv(64),
            child: Text(
              alarm.timeLabel,
              style: TextStyle(
                fontSize: context.tv(20),
                fontWeight: FontWeight.w400,
                color: color,
                fontFeatures: tabularFigures,
              ),
            ),
          ),
          Expanded(
            child: Text(
              alarm.label.isEmpty
                  ? alarm.repeatLabel
                  : '${alarm.label}  ·  ${alarm.repeatLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: context.tv(13),
                color: alarm.enabled
                    ? TvColors.textSecondary
                    : TvColors.textMuted,
              ),
            ),
          ),
          Container(
            width: context.tv(8),
            height: context.tv(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: alarm.enabled ? TvColors.success : TvColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
