import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/glass_panel.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../card_rating_model.dart';
import '../study_text.dart';

class StudyRatingBar extends StatelessWidget {
  const StudyRatingBar({
    super.key,
    required this.enabled,
    required this.onRating,
    this.intervalLabels,
  });

  final bool enabled;
  final ValueChanged<CardRating> onRating;
  final Map<CardRating, String>? intervalLabels;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showShortcuts = Responsive.isWebDesktop(context);

    return Row(
      children: [
        Expanded(
          child: _RatingButton(
            label: StudyText.again,
            intervalLabel: intervalLabels?[CardRating.again],
            shortcutKey: showShortcuts ? '1' : null,
            color: AppColors.error,
            isDark: isDark,
            enabled: enabled,
            onPressed: () => onRating(CardRating.again),
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Expanded(
          child: _RatingButton(
            label: StudyText.hard,
            intervalLabel: intervalLabels?[CardRating.hard],
            shortcutKey: showShortcuts ? '2' : null,
            color: AppColors.warning,
            isDark: isDark,
            enabled: enabled,
            onPressed: () => onRating(CardRating.hard),
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Expanded(
          child: _RatingButton(
            label: StudyText.good,
            intervalLabel: intervalLabels?[CardRating.good],
            shortcutKey: showShortcuts ? '3' : null,
            color: AppColors.accent,
            isDark: isDark,
            enabled: enabled,
            onPressed: () => onRating(CardRating.good),
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Expanded(
          child: _RatingButton(
            label: StudyText.easy,
            intervalLabel: intervalLabels?[CardRating.easy],
            shortcutKey: showShortcuts ? '4' : null,
            color: AppColors.success,
            isDark: isDark,
            enabled: enabled,
            onPressed: () => onRating(CardRating.easy),
          ),
        ),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    required this.label,
    required this.color,
    required this.isDark,
    required this.enabled,
    required this.onPressed,
    this.intervalLabel,
    this.shortcutKey,
  });

  final String label;
  final String? intervalLabel;
  final String? shortcutKey;
  final Color color;
  final bool isDark;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final hasInterval = intervalLabel != null && intervalLabel!.isNotEmpty;

    return PressableScale(
      onTap: enabled ? onPressed : null,
      child: GlassPanel(
        isDark: isDark,
        showGlow: false,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        borderColor: enabled
            ? color.withValues(alpha: 0.35)
            : (AppColors.border),
        padding: EdgeInsets.zero,
        child: SizedBox(
          height: hasInterval ? 62 : 56,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.sm,
                  vertical: AppDimensions.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (shortcutKey != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(
                                alpha: isDark ? 0.16 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: color.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              shortcutKey!,
                              style: AppTypography.labelSmall.copyWith(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.xs),
                        ],
                        Text(
                          label,
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: enabled ? color : (AppColors.textTertiary),
                          ),
                        ),
                      ],
                    ),
                    if (hasInterval) ...[
                      const SizedBox(height: 2),
                      Text(
                        intervalLabel!,
                        style: AppTypography.labelSmall.copyWith(
                          color: enabled
                              ? AppColors.textSecondary
                              : AppColors.textTertiary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
