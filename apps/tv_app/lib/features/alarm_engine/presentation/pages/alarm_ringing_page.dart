import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/tv_button.dart';
import '../../../home/presentation/cubit/clock_cubit.dart';
import '../cubit/ringing_cubit.dart';
import '../widgets/empty_playlist_alarm.dart';
import '../widgets/youtube_alarm_player.dart';

/// Full-screen alarm: the playlist plays edge to edge; the first key press
/// on the remote reveals Snooze / Stop (so a stray press cannot dismiss it).
class AlarmRingingPage extends StatefulWidget {
  const AlarmRingingPage({super.key});

  static const routeName = '/ringing';

  static Route<void> route() => PageRouteBuilder<void>(
    settings: const RouteSettings(name: routeName),
    opaque: true,
    transitionDuration: const Duration(milliseconds: 600),
    pageBuilder: (_, _, _) => const AlarmRingingPage(),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  @override
  State<AlarmRingingPage> createState() => _AlarmRingingPageState();
}

class _AlarmRingingPageState extends State<AlarmRingingPage> {
  static const _controlsTimeout = Duration(seconds: 8);

  final _snoozeFocus = FocusNode(debugLabel: 'snooze');
  final _rootFocus = FocusNode(debugLabel: 'ringing-root');
  bool _controlsVisible = false;
  Timer? _hideTimer;

  void _showControls() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_controlsTimeout, _hideControls);
    if (_controlsVisible) return;
    setState(() => _controlsVisible = true);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _snoozeFocus.requestFocus(),
    );
  }

  void _hideControls() {
    if (!mounted) return;
    setState(() => _controlsVisible = false);
    _rootFocus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!_controlsVisible) {
      _showControls();
      return KeyEventResult.handled; // Swallow the first press.
    }
    _showControls(); // Any key keeps the controls alive.
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _snoozeFocus.dispose();
    _rootFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showControls();
      },
      child: Focus(
        focusNode: _rootFocus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: BlocBuilder<RingingCubit, RingingState>(
            buildWhen: (a, b) =>
                a.loading != b.loading ||
                a.offline != b.offline ||
                a.queue.isEmpty != b.queue.isEmpty,
            builder: (context, state) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (state.loading)
                    const SizedBox.shrink()
                  else if (state.queue.isEmpty)
                    const EmptyPlaylistAlarm()
                  else if (state.offline)
                    const EmptyPlaylistAlarm(
                      title: "Can't reach YouTube",
                      message: 'Check the TV\'s internet connection.',
                    )
                  else
                    const YoutubeAlarmPlayer(),
                  _TopOverlay(
                    visible:
                        _controlsVisible ||
                        state.queue.isEmpty ||
                        state.offline,
                  ),
                  _BottomControls(
                    visible: _controlsVisible,
                    snoozeFocus: _snoozeFocus,
                  ),
                  if (!_controlsVisible) const _PressAnyKeyHint(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopOverlay extends StatelessWidget {
  const _TopOverlay({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              context.tv(48),
              context.tv(28),
              context.tv(48),
              context.tv(48),
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC000000), Color(0x00000000)],
              ),
            ),
            child: Builder(
              builder: (context) {
                final now = context.watch<ClockCubit>().state;
                final session = context.watch<RingingCubit>().state.session;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DateFormat('HH:mm').format(now),
                      style: TextStyle(
                        fontSize: context.tv(56),
                        fontWeight: FontWeight.w200,
                        height: 1,
                        fontFeatures: tabularFigures,
                      ),
                    ),
                    SizedBox(width: context.tv(20)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            session?.title ?? '',
                            style: TextStyle(
                              fontSize: context.tv(20),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            DateFormat('EEEE, d MMMM').format(now),
                            style: TextStyle(
                              fontSize: context.tv(13),
                              color: TvColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomControls extends StatelessWidget {
  const _BottomControls({required this.visible, required this.snoozeFocus});

  final bool visible;
  final FocusNode snoozeFocus;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RingingCubit>();
    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 1),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            context.tv(48),
            context.tv(56),
            context.tv(48),
            context.tv(32),
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xE6000000), Color(0x00000000)],
            ),
          ),
          child: ExcludeFocus(
            excluding: !visible,
            child: Row(
              children: [
                Expanded(
                  child: BlocBuilder<RingingCubit, RingingState>(
                    builder: (context, state) {
                      final item = state.current;
                      if (item == null) return const SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'NOW PLAYING  ${state.index + 1} / '
                            '${state.queue.length}',
                            style: TextStyle(
                              fontSize: context.tv(11),
                              letterSpacing: 1.4,
                              color: TvColors.amber,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: context.tv(4)),
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: context.tv(17)),
                          ),
                          if (item.author.isNotEmpty)
                            Text(
                              item.author,
                              style: TextStyle(
                                fontSize: context.tv(12),
                                color: TvColors.textSecondary,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                SizedBox(width: context.tv(24)),
                BlocSelector<RingingCubit, RingingState, bool>(
                  selector: (state) => state.queue.length > 1,
                  builder: (context, canSkip) => TvButton(
                    label: 'Next video',
                    icon: Icons.skip_next_rounded,
                    onPressed: canSkip ? cubit.next : null,
                  ),
                ),
                SizedBox(width: context.tv(12)),
                TvButton(
                  label: 'Snooze 10 min',
                  icon: Icons.snooze_rounded,
                  focusNode: snoozeFocus,
                  onPressed: cubit.snooze,
                ),
                SizedBox(width: context.tv(12)),
                TvButton(
                  label: 'Stop',
                  icon: Icons.stop_circle_outlined,
                  destructive: true,
                  onPressed: cubit.stop,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PressAnyKeyHint extends StatelessWidget {
  const _PressAnyKeyHint();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: context.tv(32),
      bottom: context.tv(24),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.tv(12),
          vertical: context.tv(6),
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(context.tv(20)),
        ),
        child: Text(
          'Press OK on your remote for options',
          style: TextStyle(
            fontSize: context.tv(11),
            color: TvColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
