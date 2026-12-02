import 'package:flutter/material.dart';

import '../../../../core/theme/tv_theme.dart';

/// Explains the one permission needed for alarms to appear over other apps.
class SetupBanner extends StatelessWidget {
  const SetupBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.tv(16),
        vertical: context.tv(10),
      ),
      decoration: BoxDecoration(
        color: TvColors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(context.tv(12)),
        border: Border.all(color: TvColors.amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: TvColors.amber,
            size: context.tv(18),
          ),
          SizedBox(width: context.tv(12)),
          Expanded(
            child: Text(
              'Alarms may not wake the TV or open over other apps yet. '
              'Open "Wake-up check" below to fix it.',
              style: TextStyle(fontSize: context.tv(12.5)),
            ),
          ),
        ],
      ),
    );
  }
}
