import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/brand_logo.dart';
import '../../../../core/widgets/snackbars.dart';
import '../../domain/entities/discovered_tv.dart';
import '../cubit/discovery_cubit.dart';
import '../cubit/session_cubit.dart';
import '../widgets/radar_pulse.dart';
import '../widgets/tv_tile.dart';
import 'pair_page.dart';

/// First screen: find a Wakelist TV on the Wi-Fi, or type its address.
class ConnectPage extends StatelessWidget {
  const ConnectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DiscoveryCubit>()..scan(),
      child: const _ConnectView(),
    );
  }
}

class _ConnectView extends StatefulWidget {
  const _ConnectView();

  @override
  State<_ConnectView> createState() => _ConnectViewState();
}

class _ConnectViewState extends State<_ConnectView> {
  @override
  void initState() {
    super.initState();
    final session = context.read<SessionCubit>().state;
    if (session is SessionDisconnected && session.message != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.showMessage(session.message!),
      );
    }
  }

  void _openPairing(DiscoveredTv tv) =>
      Navigator.of(context).push(PairPage.route(tv));

  Future<void> _enterAddress() async {
    final cubit = context.read<DiscoveryCubit>();
    final address = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddressSheet(),
    );
    if (address == null || !mounted) return;
    final tv = await cubit.findByAddress(address);
    if (!mounted) return;
    if (tv != null) {
      _openPairing(tv);
    } else if (cubit.state.error != null) {
      context.showMessage(cubit.state.error!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<DiscoveryCubit, DiscoveryState>(
          builder: (context, state) {
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const BrandLogo(size: 32),
                        const SizedBox(width: 10),
                        Text(
                          'Wakelist',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 8),
                    child: Column(
                      children: [
                        RadarPulse(active: state.scanning),
                        const SizedBox(height: 24),
                        Text(
                          state.scanning
                              ? 'Looking for your TV…'
                              : (state.tvs.isEmpty
                                    ? 'No TV found yet'
                                    : 'Choose your TV'),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Open Wakelist on your Android TV and keep this '
                          'phone on the same Wi-Fi network.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  sliver: SliverList.separated(
                    itemCount: state.tvs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => TvTile(
                      tv: state.tvs[index],
                      onTap: () => _openPairing(state.tvs[index]),
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: state.lookingUp ? null : _enterAddress,
                          icon: state.lookingUp
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.keyboard_rounded),
                          label: const Text('Enter TV address'),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: state.scanning
                              ? null
                              : context.read<DiscoveryCubit>().scan,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Search again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AddressSheet extends StatefulWidget {
  const _AddressSheet();

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Enter TV address',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'It is shown on the TV under "Pair phone".',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: '192.168.1.20',
              prefixIcon: Icon(Icons.lan_rounded),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _submit, child: const Text('Connect')),
        ],
      ),
    );
  }
}
