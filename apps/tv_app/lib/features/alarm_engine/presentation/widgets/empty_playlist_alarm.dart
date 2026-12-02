import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/tv_theme.dart';

/// Shown when the playlist is empty: pulsing sunrise and a repeating chime,
/// so the alarm still wakes you up.
class EmptyPlaylistAlarm extends StatefulWidget {
  const EmptyPlaylistAlarm({
    super.key,
    this.title = 'Your playlist is empty',
    this.message = 'Add YouTube videos from the Wakelist Remote app.',
  });

  final String title;
  final String message;

  @override
  State<EmptyPlaylistAlarm> createState() => _EmptyPlaylistAlarmState();
}

class _EmptyPlaylistAlarmState extends State<EmptyPlaylistAlarm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  late final Timer _chime;

  @override
  void initState() {
    super.initState();
    _chime = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => SystemSound.play(SystemSoundType.alert),
    );
  }

  @override
  void dispose() {
    _chime.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = context.tv(220);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                painter: _PulsePainter(_pulse.value),
                child: Center(
                  child: Icon(
                    Icons.alarm_rounded,
                    size: context.tv(64),
                    color: TvColors.amber,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: context.tv(16)),
          Text(
            widget.title,
            style: TextStyle(
              fontSize: context.tv(18),
              color: TvColors.textSecondary,
            ),
          ),
          SizedBox(height: context.tv(4)),
          Text(
            widget.message,
            style: TextStyle(
              fontSize: context.tv(13),
              color: TvColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1;
      final paint = Paint()
        ..color = TvColors.sunrise.withValues(alpha: (1 - t) * 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, maxRadius * (0.35 + 0.65 * t), paint);
    }
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
