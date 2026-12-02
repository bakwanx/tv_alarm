import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/tv_theme.dart';
import '../../../remote_api/presentation/cubit/server_cubit.dart';

/// Shows whether phones can reach this TV, and at which address.
class ConnectionChip extends StatelessWidget {
  const ConnectionChip({super.key, required this.pairedCount});

  final int pairedCount;

  @override
  Widget build(BuildContext context) {
    final server = context.watch<ServerCubit>().state;
    final (color, text) = switch (server.status) {
      ServerStatus.starting => (TvColors.amber, 'Starting…'),
      ServerStatus.failed => (TvColors.danger, 'Remote unavailable'),
      ServerStatus.running when server.primaryAddress == null => (
        TvColors.danger,
        'No network',
      ),
      ServerStatus.running => (
        TvColors.success,
        '${server.primaryAddress}  ·  $pairedCount '
            '${pairedCount == 1 ? 'phone' : 'phones'}',
      ),
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: context.tv(8),
          height: context.tv(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [BoxShadow(color: color, blurRadius: context.tv(8))],
          ),
        ),
        SizedBox(width: context.tv(10)),
        Text(
          text,
          style: TextStyle(
            fontSize: context.tv(13),
            color: TvColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
