import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/theme/tv_theme.dart';
import 'core/widgets/tv_shortcuts.dart';
import 'features/alarm_engine/presentation/cubit/ringing_cubit.dart';
import 'features/alarm_engine/presentation/pages/alarm_ringing_page.dart';
import 'features/home/presentation/cubit/clock_cubit.dart';
import 'features/home/presentation/cubit/home_cubit.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/remote_api/presentation/cubit/server_cubit.dart';

class WakelistTvApp extends StatefulWidget {
  const WakelistTvApp({super.key});

  @override
  State<WakelistTvApp> createState() => _WakelistTvAppState();
}

class _WakelistTvAppState extends State<WakelistTvApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  bool _ringingRouteShown = false;

  void _onRingingChanged(BuildContext context, RingingState state) {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      // The first frame is not built yet (app launched by the alarm).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          _onRingingChanged(context, context.read<RingingCubit>().state);
        }
      });
      return;
    }
    if (state.isRinging && !_ringingRouteShown) {
      _ringingRouteShown = true;
      navigator.push(AlarmRingingPage.route());
    } else if (!state.isRinging && _ringingRouteShown) {
      _ringingRouteShown = false;
      navigator.popUntil(
        (route) => route.settings.name != AlarmRingingPage.routeName,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<ServerCubit>()..start()),
        BlocProvider(create: (_) => sl<RingingCubit>(), lazy: false),
        BlocProvider(create: (_) => sl<HomeCubit>()),
        BlocProvider(create: (_) => ClockCubit()),
      ],
      child: BlocListener<RingingCubit, RingingState>(
        listenWhen: (a, b) => a.isRinging != b.isRinging,
        listener: _onRingingChanged,
        child: MaterialApp(
          title: 'Wakelist TV',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          theme: buildTvTheme(),
          shortcuts: {...WidgetsApp.defaultShortcuts, ...tvActivateShortcuts},
          home: const HomePage(),
        ),
      ),
    );
  }
}
