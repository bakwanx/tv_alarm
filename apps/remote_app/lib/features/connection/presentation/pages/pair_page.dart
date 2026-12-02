import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/discovered_tv.dart';
import '../cubit/pair_cubit.dart';
import '../cubit/session_cubit.dart';
import '../widgets/otp_input.dart';

class PairPage extends StatelessWidget {
  const PairPage({super.key, required this.tv});

  final DiscoveredTv tv;

  static Route<void> route(DiscoveredTv tv) =>
      MaterialPageRoute(builder: (_) => PairPage(tv: tv));

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PairCubit(pairWithTv: sl(), tv: tv),
      child: const _PairView(),
    );
  }
}

class _PairView extends StatefulWidget {
  const _PairView();

  @override
  State<_PairView> createState() => _PairViewState();
}

class _PairViewState extends State<_PairView>
    with SingleTickerProviderStateMixin {
  final _otpKey = GlobalKey<OtpInputState>();
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String _code = '';

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _submit() => context.read<PairCubit>().submit(_code);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tv = context.read<PairCubit>().tv;

    return BlocConsumer<PairCubit, PairState>(
      listener: (context, state) {
        if (state.status == PairStatus.success && state.session != null) {
          context.read<SessionCubit>().connected(state.session!);
        } else if (state.status == PairStatus.failure) {
          _shake.forward(from: 0);
          _otpKey.currentState?.clear();
          setState(() => _code = '');
        }
      },
      builder: (context, state) {
        final submitting = state.status == PairStatus.submitting;
        return Scaffold(
          appBar: AppBar(),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Center(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: Brand.sunriseGradient,
                    ),
                    child: const Icon(
                      Icons.phonelink_lock_rounded,
                      size: 34,
                      color: Color(0xFF1A0E08),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Enter pairing code',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'On ${tv.name}, choose "Pair phone" to show a '
                  '${WakelistProtocol.otpLength}-digit code.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 36),
                AnimatedBuilder(
                  animation: _shake,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      math.sin(_shake.value * math.pi * 6) *
                          12 *
                          (1 - _shake.value),
                      0,
                    ),
                    child: child,
                  ),
                  child: OtpInput(
                    key: _otpKey,
                    length: WakelistProtocol.otpLength,
                    enabled: !submitting,
                    hasError:
                        state.status == PairStatus.failure && _code.isEmpty,
                    onChanged: (value) => setState(() => _code = value),
                    onCompleted: (value) {
                      _code = value;
                      _submit();
                    },
                  ),
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: state.status == PairStatus.failure
                      ? Text(
                          state.message ?? 'Pairing failed.',
                          key: ValueKey(state.attempt),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: theme.colorScheme.error),
                        )
                      : const SizedBox(height: 20),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed:
                      submitting || _code.length != WakelistProtocol.otpLength
                      ? null
                      : _submit,
                  child: submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : const Text('Pair'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Connecting to ${tv.address}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
