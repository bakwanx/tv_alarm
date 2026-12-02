import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Expanding rings around a TV icon while searching the network.
class RadarPulse extends StatefulWidget {
  const RadarPulse({super.key, required this.active, this.size = 180});

  final bool active;
  final double size;

  @override
  State<RadarPulse> createState() => _RadarPulseState();
}

class _RadarPulseState extends State<RadarPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.repeat();
  }

  @override
  void didUpdateWidget(RadarPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.active && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          painter: _RingsPainter(
            progress: _controller.value,
            visible: widget.active,
          ),
          child: child,
        ),
        child: Center(
          child: Container(
            width: widget.size * 0.4,
            height: widget.size * 0.4,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: Brand.sunriseGradient,
            ),
            child: Icon(
              Icons.tv_rounded,
              size: widget.size * 0.2,
              color: const Color(0xFF1A0E08),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.progress, required this.visible});

  final double progress;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible) return;
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1;
      canvas.drawCircle(
        center,
        maxRadius * (0.2 + 0.8 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Brand.sunrise.withValues(alpha: (1 - t) * 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.progress != progress || old.visible != visible;
}
