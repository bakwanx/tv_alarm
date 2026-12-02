import 'package:flutter/material.dart';

import '../theme/tv_theme.dart';

/// A D-pad friendly button: grows and glows when focused, activates with
/// the remote's OK / Enter key (via [ActivateIntent]) or a tap.
class TvButton extends StatefulWidget {
  const TvButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.autofocus = false,
    this.focusNode,
    this.destructive = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool destructive;

  @override
  State<TvButton> createState() => _TvButtonState();
}

class _TvButtonState extends State<TvButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final accent = widget.destructive ? TvColors.danger : TvColors.sunrise;
    final foreground = _focused
        ? (widget.destructive ? Colors.white : const Color(0xFF1A0E08))
        : (enabled ? TvColors.textPrimary : TvColors.textMuted);

    return FocusableActionDetector(
      enabled: enabled,
      autofocus: widget.autofocus,
      focusNode: widget.focusNode,
      onFocusChange: (focused) => setState(() => _focused = focused),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onPressed?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedScale(
          scale: _focused ? 1.06 : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: EdgeInsets.symmetric(
              horizontal: context.tv(20),
              vertical: context.tv(12),
            ),
            decoration: BoxDecoration(
              gradient: _focused && !widget.destructive
                  ? TvColors.sunriseGradient
                  : null,
              color: _focused
                  ? (widget.destructive ? accent : null)
                  : TvColors.surfaceHigh.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(context.tv(14)),
              border: Border.all(
                color: _focused ? Colors.transparent : TvColors.outline,
              ),
              boxShadow: _focused
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.45),
                        blurRadius: context.tv(24),
                        spreadRadius: context.tv(1),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: foreground, size: context.tv(18)),
                  SizedBox(width: context.tv(10)),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: context.tv(15),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
