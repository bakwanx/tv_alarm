import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/tv_theme.dart';
import '../cubit/clock_cubit.dart';

class ClockDisplay extends StatelessWidget {
  const ClockDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    final now = context.watch<ClockCubit>().state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              DateFormat('HH:mm').format(now),
              style: TextStyle(
                fontSize: context.tv(150),
                fontWeight: FontWeight.w100,
                height: 1,
                letterSpacing: -context.tv(4),
                fontFeatures: tabularFigures,
              ),
            ),
            SizedBox(width: context.tv(12)),
            Text(
              DateFormat('ss').format(now),
              style: TextStyle(
                fontSize: context.tv(34),
                fontWeight: FontWeight.w200,
                color: TvColors.amber,
                fontFeatures: tabularFigures,
              ),
            ),
          ],
        ),
        SizedBox(height: context.tv(4)),
        Text(
          DateFormat('EEEE, d MMMM').format(now),
          style: TextStyle(
            fontSize: context.tv(22),
            fontWeight: FontWeight.w300,
            color: TvColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
