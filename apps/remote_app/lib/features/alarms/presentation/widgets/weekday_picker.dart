import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

/// Seven round toggles, Monday first.
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onToggle,
  });

  final Set<Weekday> selected;
  final ValueChanged<Weekday> onToggle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final day in Weekday.values)
          Semantics(
            label: day.label,
            selected: selected.contains(day),
            button: true,
            child: InkResponse(
              onTap: () => onToggle(day),
              radius: 26,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected.contains(day)
                      ? scheme.primary
                      : scheme.surfaceContainerHigh,
                ),
                child: Text(
                  day.initial,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected.contains(day)
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact read-only day row used on alarm cards.
class WeekdayDots extends StatelessWidget {
  const WeekdayDots({super.key, required this.days, required this.enabled});

  final Set<Weekday> days;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final day in Weekday.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              day.initial,
              style: TextStyle(
                fontSize: 13,
                fontWeight: days.contains(day)
                    ? FontWeight.w700
                    : FontWeight.w400,
                color: days.contains(day) && enabled
                    ? scheme.primary
                    : scheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
      ],
    );
  }
}
