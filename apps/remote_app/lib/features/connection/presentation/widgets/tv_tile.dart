import 'package:flutter/material.dart';

import '../../domain/entities/discovered_tv.dart';

class TvTile extends StatelessWidget {
  const TvTile({super.key, required this.tv, required this.onTap});

  final DiscoveredTv tv;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: Icon(Icons.tv_rounded, color: theme.colorScheme.primary),
        ),
        title: Text(
          tv.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(tv.address),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
