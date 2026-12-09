import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_themes.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/theme_preference_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/adaptive_modal.dart';
import '../../../core/widgets/glass_panel.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../profile_text.dart';

class AppearanceTile extends ConsumerWidget {
  const AppearanceTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(themePreferenceProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PressableScale(
      onTap: () => _showThemePicker(context),
      child: GlassPanel(
        isDark: isDark,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        showGlow: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.lg,
          vertical: AppDimensions.sm,
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.sm),
                child: Icon(
                  Icons.brightness_6_outlined,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ProfileText.appearance,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    _labelFor(preference),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  Future<void> _showThemePicker(BuildContext context) {
    final isWebDesktop = Responsive.isWebDesktop(context);
    return showAdaptiveSheetOrDialog<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      maxDialogWidth: 420,
      wrapDialogSurface: true,
      builder: (sheetContext) => Consumer(
        builder: (context, sheetRef, child) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppDimensions.lg,
            isWebDesktop ? AppDimensions.xl : 0,
            AppDimensions.lg,
            AppDimensions.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ProfileText.chooseTheme,
                style: AppTypography.headingMedium.copyWith(
                  color: Theme.of(sheetContext).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              for (final palette in AppThemes.all)
                _ThemeOptionTile(
                  palette: palette,
                  selected:
                      sheetRef.watch(themePreferenceProvider) == palette.id,
                  onTap: () => _select(sheetContext, sheetRef, palette.id),
                ),
              _ThemeOptionTile(
                selected:
                    AppThemes.fixedPalette(
                      sheetRef.watch(themePreferenceProvider),
                    ) ==
                    null,
                onTap: () =>
                    _select(sheetContext, sheetRef, AppThemes.systemPreference),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _select(
    BuildContext sheetContext,
    WidgetRef ref,
    String preference,
  ) async {
    await ref.read(themePreferenceProvider.notifier).select(preference);
    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
  }

  static String _labelFor(String preference) =>
      AppThemes.fixedPalette(preference)?.name ?? ProfileText.systemTheme;
}

/// Um tema do registro ou, sem [palette], o modo automático.
class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppPalette? palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = this.palette;

    return ListTile(
      minTileHeight: AppDimensions.minTouchTarget,
      leading: palette == null
          ? Icon(Icons.brightness_auto_outlined, color: AppColors.textPrimary)
          : _PaletteSwatch(palette: palette),
      title: Text(palette?.name ?? ProfileText.systemTheme),
      subtitle: Text(
        palette?.description ??
            ProfileText.systemThemeHint(
              AppThemes.defaultLight.name,
              AppThemes.defaultDark.name,
            ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: AppColors.primary)
          : null,
      selected: selected,
      selectedColor: AppColors.textPrimary,
      onTap: onTap,
    );
  }
}

/// Amostra do tema: fundo, superfície e a cor de destaque.
class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppDimensions.xxxl,
      height: AppDimensions.xxxl,
      decoration: BoxDecoration(
        color: palette.background,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderStrong),
      ),
      alignment: Alignment.center,
      child: Container(
        width: AppDimensions.md,
        height: AppDimensions.md,
        decoration: BoxDecoration(
          color: palette.accent,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
