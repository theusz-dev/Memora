import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../deck_text.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../core/widgets/neon_button.dart';

class EmptyFocusCard extends StatefulWidget {
  const EmptyFocusCard({
    super.key,
    required this.isDark,
    required this.onCreateDeck,
  });

  final bool isDark;
  final VoidCallback onCreateDeck;

  @override
  State<EmptyFocusCard> createState() => _EmptyFocusCardState();
}

class _EmptyFocusCardState extends State<EmptyFocusCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  static bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: AppDimensions.animPulse,
      value: 0.5,
    );
    if (!_isWidgetTest) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      isDark: widget.isDark,
      glowColor: AppColors.glow,
      padding: const EdgeInsets.all(AppDimensions.xxl),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -48,
            right: -48,
            child: IgnorePointer(
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.glowAlpha(widget.isDark ? 0.28 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  return Container(
                    width: AppDimensions.huge + AppDimensions.lg,
                    height: AppDimensions.huge + AppDimensions.lg,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.glowAlpha(
                            0.25 + _pulse.value * 0.25,
                          ),
                          blurRadius:
                              AppDimensions.glowBlur + _pulse.value * 12,
                        ),
                      ],
                    ),
                    child: child,
                  );
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.18),
                        AppColors.accent.withValues(alpha: 0.12),
                      ],
                    ),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.auto_awesome_outlined,
                      size: AppDimensions.huge,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              Text(
                DeckText.emptyTitle,
                textAlign: TextAlign.center,
                style: AppTypography.headingMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                DeckText.emptyMessage,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.xl),
              NeonButton(
                label: DeckText.createAiDeck,
                subtitle: DeckText.aiDeckCaption,
                icon: Icons.auto_awesome,
                onPressed: widget.onCreateDeck,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
