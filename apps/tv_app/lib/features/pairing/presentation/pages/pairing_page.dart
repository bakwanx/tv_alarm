import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/tv_theme.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/tv_button.dart';
import '../../../remote_api/presentation/cubit/server_cubit.dart';
import '../cubit/pairing_cubit.dart';

class PairingPage extends StatelessWidget {
  const PairingPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const PairingPage());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PairingCubit>()..start(),
      child: const _PairingView(),
    );
  }
}

class _PairingView extends StatefulWidget {
  const _PairingView();

  @override
  State<_PairingView> createState() => _PairingViewState();
}

class _PairingViewState extends State<_PairingView> {
  Timer? _closeTimer;

  @override
  void dispose() {
    _closeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PairingCubit, PairingState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        switch (state.status) {
          case PairingStatus.paired:
            _closeTimer = Timer(const Duration(seconds: 3), () {
              if (context.mounted) Navigator.of(context).maybePop();
            });
          case PairingStatus.timedOut:
            Navigator.of(context).maybePop();
          case PairingStatus.waiting:
            break;
        }
      },
      child: Scaffold(
        body: AmbientBackground(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.tv(56),
              vertical: context.tv(40),
            ),
            child: Row(
              children: [
                const Expanded(flex: 5, child: _Instructions()),
                SizedBox(width: context.tv(40)),
                const Expanded(flex: 6, child: _CodePanel()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Instructions extends StatelessWidget {
  const _Instructions();

  @override
  Widget build(BuildContext context) {
    final server = context.watch<ServerCubit>().state;
    final address = server.primaryAddress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Pair your phone',
          style: TextStyle(
            fontSize: context.tv(34),
            fontWeight: FontWeight.w300,
          ),
        ),
        SizedBox(height: context.tv(8)),
        Text(
          'Manage alarms and your playlist from the Wakelist Remote app.',
          style: TextStyle(
            fontSize: context.tv(14),
            color: TvColors.textSecondary,
          ),
        ),
        SizedBox(height: context.tv(28)),
        const _Step(
          number: 1,
          text: 'Connect your phone to the same Wi-Fi as this TV.',
        ),
        const _Step(
          number: 2,
          text: 'Open Wakelist Remote and pick this TV from the list.',
        ),
        const _Step(number: 3, text: 'Enter the 5-digit code shown here.'),
        SizedBox(height: context.tv(20)),
        if (address != null)
          Text(
            'TV not listed? Enter $address manually.',
            style: TextStyle(
              fontSize: context.tv(12),
              color: TvColors.textMuted,
            ),
          ),
        SizedBox(height: context.tv(28)),
        TvButton(
          label: 'Done',
          icon: Icons.arrow_back_rounded,
          autofocus: true,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.tv(14)),
      child: Row(
        children: [
          Container(
            width: context.tv(26),
            height: context.tv(26),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: TvColors.amber, width: 1.4),
            ),
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: context.tv(12),
                color: TvColors.amber,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(width: context.tv(14)),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: context.tv(15))),
          ),
        ],
      ),
    );
  }
}

class _CodePanel extends StatelessWidget {
  const _CodePanel();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PairingCubit, PairingState>(
      builder: (context, state) {
        return GlassCard(
          padding: EdgeInsets.all(context.tv(32)),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: state.status == PairingStatus.paired
                ? _PairedSuccess(
                    key: const ValueKey('paired'),
                    name: state.pairedDevice?.name ?? 'Your phone',
                  )
                : _CodeDisplay(key: const ValueKey('code'), state: state),
          ),
        );
      },
    );
  }
}

class _CodeDisplay extends StatelessWidget {
  const _CodeDisplay({super.key, required this.state});

  final PairingState state;

  @override
  Widget build(BuildContext context) {
    final code = state.session?.code ?? '';
    final locked = state.isLocked;
    final remaining = state.remaining;
    final countdown =
        '${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'PAIRING CODE',
          style: TextStyle(
            fontSize: context.tv(12),
            letterSpacing: 2,
            color: TvColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: context.tv(20)),
        AnimatedOpacity(
          opacity: locked ? 0.25 : 1,
          duration: const Duration(milliseconds: 300),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final digit in code.split(''))
                Container(
                  width: context.tv(64),
                  height: context.tv(80),
                  margin: EdgeInsets.symmetric(horizontal: context.tv(6)),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TvColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(context.tv(14)),
                    border: Border.all(
                      color: TvColors.amber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    digit,
                    style: TextStyle(
                      fontSize: context.tv(44),
                      fontWeight: FontWeight.w300,
                      fontFeatures: tabularFigures,
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: context.tv(24)),
        ClipRRect(
          borderRadius: BorderRadius.circular(context.tv(4)),
          child: SizedBox(
            height: context.tv(5),
            width: context.tv(360),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: TvColors.surfaceHigh),
                ),
                FractionallySizedBox(
                  widthFactor: locked ? 0 : state.remainingFraction,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: TvColors.sunriseGradient,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: context.tv(12)),
        Text(
          locked
              ? 'Too many wrong attempts. Pairing paused for a moment.'
              : 'New code in $countdown',
          style: TextStyle(
            fontSize: context.tv(13),
            color: locked ? TvColors.danger : TvColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PairedSuccess extends StatelessWidget {
  const _PairedSuccess({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: context.tv(84),
          height: context.tv(84),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: TvColors.success.withValues(alpha: 0.15),
          ),
          child: Icon(
            Icons.check_rounded,
            color: TvColors.success,
            size: context.tv(48),
          ),
        ),
        SizedBox(height: context.tv(18)),
        Text(
          '$name is connected',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: context.tv(22),
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: context.tv(6)),
        Text(
          'You can now set alarms from your phone.',
          style: TextStyle(
            fontSize: context.tv(13),
            color: TvColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
