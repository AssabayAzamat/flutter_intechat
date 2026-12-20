import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/ui/buttons.dart';
import '../../../core/ui/cards.dart';
import '../../../core/ui/chips.dart';
import '../../../core/ui/tokens.dart';
import '../data/recommendation.dart';

/// Learning-path suggestion built from the events the user marked.
class AdvisorCard extends StatelessWidget {
  final Recommendation suggestion;
  final VoidCallback onSeePath;

  /// Null when the server has no model key.
  final VoidCallback? onAskAi;

  const AdvisorCard({
    super.key,
    required this.suggestion,
    required this.onSeePath,
    this.onAskAi,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return AppCard(
      color: c.primarySoft,
      borderColor: c.primarySoftBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.sparkles, size: 16, color: c.onPrimarySoft),
              const SizedBox(width: 6),
              const SectionLabel('Skill advisor'),
            ],
          ),
          const SizedBox(height: 8),
          Text(suggestion.title, style: text.titleMedium),
          const SizedBox(height: 4),
          Text(suggestion.description, style: text.bodySmall),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppButton(label: 'See path', onPressed: onSeePath),
              if (onAskAi != null)
                AppButton(
                  label: 'Ask AI',
                  kind: AppButtonKind.outline,
                  onPressed: onAskAi,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
