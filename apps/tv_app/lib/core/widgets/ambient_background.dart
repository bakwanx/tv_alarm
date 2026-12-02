import 'package:flutter/material.dart';

import '../theme/tv_theme.dart';

/// Slowly drifting sunrise glows on a night-sky gradient.
///
/// Uses only gradients (no blur filters) so it stays smooth on low-end TV
/// GPUs.
class AmbientBackground extends StatefulWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AmbientBackground> createState() => _AmbientBackgroundState();
}

class _AmbientBackgroundState extends State<AmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0E24), TvColors.background, Color(0xFF140D1F)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = Curves.easeInOut.transform(_controller.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  _Glow(
                    alignment: Alignment(-0.9 + 0.3 * t, 1.1 - 0.15 * t),
                    color: TvColors.sunrise.withValues(alpha: 0.22),
                    radius: 1.1,
                  ),
                  _Glow(
                    alignment: Alignment(1.0 - 0.25 * t, -0.9 + 0.2 * t),
                    color: TvColors.lavender.withValues(alpha: 0.16),
                    radius: 0.9,
                  ),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.alignment,
    required this.color,
    required this.radius,
  });

  final Alignment alignment;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: radius,
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
