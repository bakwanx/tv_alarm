import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/brand_logo.dart';
import 'features/connection/presentation/cubit/session_cubit.dart';
import 'features/connection/presentation/pages/connect_page.dart';
import 'features/home/presentation/pages/home_shell.dart';

class WakelistRemoteApp extends StatefulWidget {
  const WakelistRemoteApp({super.key});

  @override
  State<WakelistRemoteApp> createState() => _WakelistRemoteAppState();
}

class _WakelistRemoteAppState extends State<WakelistRemoteApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SessionCubit>()..restore(),
      child: BlocListener<SessionCubit, SessionState>(
        listenWhen: (a, b) => a.runtimeType != b.runtimeType,
        // Drop pushed routes (pairing, editors) when switching trees.
        listener: (_, _) =>
            _navigatorKey.currentState?.popUntil((route) => route.isFirst),
        child: MaterialApp(
          title: 'Wakelist Remote',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navigatorKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: BlocBuilder<SessionCubit, SessionState>(
            buildWhen: (a, b) =>
                a.runtimeType != b.runtimeType ||
                (a is SessionConnected && b is SessionConnected),
            builder: (context, state) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: switch (state) {
                SessionLoading() => const _Splash(),
                SessionDisconnected() => const ConnectPage(),
                SessionConnected(:final session) => HomeShell(
                  key: ValueKey(session.tvId),
                  session: session,
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: BrandLogo(size: 64)));
}
