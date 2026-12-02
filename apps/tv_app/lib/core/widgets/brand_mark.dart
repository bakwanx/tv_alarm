import 'package:flutter/material.dart';

import '../theme/tv_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: context.tv(30),
          height: context.tv(30),
          decoration: BoxDecoration(
            gradient: TvColors.sunriseGradient,
            borderRadius: BorderRadius.circular(context.tv(9)),
          ),
          child: Icon(
            Icons.wb_twilight_rounded,
            color: const Color(0xFF1A0E08),
            size: context.tv(19),
          ),
        ),
        SizedBox(width: context.tv(10)),
        Text(
          'Wakelist',
          style: TextStyle(
            fontSize: context.tv(19),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ],
    );
  }
}
