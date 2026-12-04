import 'package:flutter/material.dart';

import '../../theme/kapson_theme.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.kicker,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.accentKicker = false,
  });

  final String kicker;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool accentKicker;

  @override
  Widget build(BuildContext context) {
    final palette = context.kapson;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kicker,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: accentKicker ? palette.gold : null),
                ),
                const SizedBox(height: 4),
                Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22)),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}