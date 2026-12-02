import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/platform/remote_platform.dart';
import '../../../alarms/presentation/cubit/alarms_cubit.dart';
import '../../../alarms/presentation/pages/alarms_page.dart';
import '../../../connection/domain/entities/tv_session.dart';
import '../../../playlist/presentation/cubit/playlist_cubit.dart';
import '../../../playlist/presentation/pages/playlist_page.dart';
import '../../../tv_control/presentation/cubit/tv_status_cubit.dart';
import '../../../tv_control/presentation/pages/tv_page.dart';

/// Main screen once paired: Alarms / Playlist / TV tabs.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.session});

  final TvSession session;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AlarmsCubit>()..load()),
        BlocProvider(create: (_) => sl<PlaylistCubit>()..load()),
        BlocProvider(create: (_) => sl<TvStatusCubit>()..start()),
      ],
      child: _HomeView(session: session),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView({required this.session});

  final TvSession session;

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  static const _playlistTab = 1;

  int _index = 0;
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    final platform = sl<RemotePlatform>();
    _shareSub = platform.sharedText.listen(_onShared);
    platform.consumeInitialSharedText().then((text) {
      if (text != null) _onShared(text);
    });
  }

  /// A link shared from the YouTube app: jump to the playlist and add it.
  void _onShared(String text) {
    if (!mounted) return;
    setState(() => _index = _playlistTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PlaylistPage.addVideo(context, link: text);
    });
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const AlarmsPage(),
          const PlaylistPage(),
          TvPage(session: widget.session),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.alarm_outlined),
            selectedIcon: Icon(Icons.alarm_rounded),
            label: 'Alarms',
          ),
          NavigationDestination(
            icon: Icon(Icons.queue_music_outlined),
            selectedIcon: Icon(Icons.queue_music_rounded),
            label: 'Playlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.tv_outlined),
            selectedIcon: Icon(Icons.tv_rounded),
            label: 'TV',
          ),
        ],
      ),
    );
  }
}
