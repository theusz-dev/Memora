import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_themes.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_preference_controller.dart';
import '../../../../core/utils/connectivity_service.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../deck_repository.dart';
import '../../deck_text.dart';

/// Barra lateral fixa exibida apenas na versão Web em telas largas (>= 840px).
class HomeWebSidebar extends ConsumerWidget {
  const HomeWebSidebar({
    super.key,
    required this.currentIndex,
    required this.isDark,
    required this.onChanged,
    required this.onCreateDeck,
  });

  final int currentIndex;
  final bool isDark;
  final ValueChanged<int> onChanged;
  final VoidCallback onCreateDeck;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckCount = ref
        .watch(decksStreamProvider)
        .maybeWhen(data: (decks) => decks.length, orElse: () => null);
    final isOnline = ref
        .watch(onlineStatusProvider)
        .maybeWhen(data: (value) => value, orElse: () => true);

    return SizedBox(
      width: Responsive.webSidebarWidth,
      height: double.infinity,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppDimensions.glassBlur,
            sigmaY: AppDimensions.glassBlur,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [
                        AppColors.surfaceMuted.withValues(alpha: 0.86),
                        AppColors.background.withValues(alpha: 0.92),
                      ]
                    : [
                        AppColors.surface.withValues(alpha: 0.90),
                        AppColors.background.withValues(alpha: 0.88),
                      ],
              ),
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.lg,
                AppDimensions.xl,
                AppDimensions.lg,
                AppDimensions.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SidebarBrandHeader(isDark: isDark),
                  const SizedBox(height: AppDimensions.xl),
                  _SidebarCreateButton(onPressed: onCreateDeck),
                  const SizedBox(height: AppDimensions.xl),
                  _SidebarNavItem(
                    icon: Icons.dashboard_rounded,
                    label: DeckText.dashboard,
                    isActive: currentIndex == 0,
                    isDark: isDark,
                    onTap: () => onChanged(0),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  _SidebarNavItem(
                    icon: Icons.style_rounded,
                    label: DeckText.decks,
                    badge: deckCount != null && deckCount > 0
                        ? '$deckCount'
                        : null,
                    isActive: currentIndex == 1,
                    isDark: isDark,
                    onTap: () => onChanged(1),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  _SidebarNavItem(
                    icon: Icons.person_rounded,
                    label: DeckText.profile,
                    isActive: currentIndex == 2,
                    isDark: isDark,
                    onTap: () => onChanged(2),
                  ),
                  const Spacer(),
                  Divider(height: AppDimensions.xl, color: AppColors.border),
                  _SidebarFooter(
                    isDark: isDark,
                    isOnline: isOnline,
                    onToggleTheme: () {
                      ref
                          .read(themePreferenceProvider.notifier)
                          .select(
                            isDark
                                ? AppThemes.defaultLight.id
                                : AppThemes.defaultDark.id,
                          );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarBrandHeader extends StatelessWidget {
  const _SidebarBrandHeader({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryStrong],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.glowAlpha(0.4),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.bolt_rounded,
              color: AppColors.onPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  DeckText.webWorkspaceTagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarCreateButton extends StatelessWidget {
  const _SidebarCreateButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onPressed,
      child: Container(
        height: AppDimensions.minTouchTarget,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.primaryStrong],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.glowAlpha(0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: AppColors.onPrimary, size: 20),
            const SizedBox(width: AppDimensions.sm),
            Text(
              DeckText.newDeck,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.onPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isDark,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final bool isDark;
  final VoidCallback onTap;
  final String? badge;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeBg = widget.isDark
        ? AppColors.primary.withValues(alpha: 0.16)
        : AppColors.primary.withValues(alpha: 0.10);
    final hoverBg = widget.isDark
        ? AppColors.textPrimary.withValues(alpha: 0.05)
        : AppColors.textPrimary.withValues(alpha: 0.04);

    final fgColor = widget.isActive
        ? (widget.isDark ? AppColors.textPrimary : AppColors.primary)
        : (AppColors.textSecondary);
    final iconColor = widget.isActive
        ? (widget.isDark ? AppColors.accent : AppColors.primary)
        : (AppColors.textSecondary);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AppDimensions.animFast,
          height: AppDimensions.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
          decoration: BoxDecoration(
            color: widget.isActive
                ? activeBg
                : (_hovered ? hoverBg : Colors.transparent),
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(
              color: widget.isActive
                  ? AppColors.primary.withValues(
                      alpha: widget.isDark ? 0.35 : 0.22,
                    )
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: AppDimensions.animFast,
                width: 3,
                height: widget.isActive ? 18 : 0,
                margin: const EdgeInsets.only(right: AppDimensions.sm),
                decoration: BoxDecoration(
                  color: widget.isDark ? AppColors.accent : AppColors.primary,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                ),
              ),
              Icon(widget.icon, size: 20, color: iconColor),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Text(
                  widget.label,
                  style: AppTypography.bodyMedium.copyWith(
                    color: fgColor,
                    fontWeight: widget.isActive
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (widget.badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: widget.isActive
                        ? AppColors.primary.withValues(alpha: 0.22)
                        : (widget.isDark
                              ? AppColors.textPrimary.withValues(alpha: 0.08)
                              : AppColors.textPrimary.withValues(alpha: 0.06)),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusFull,
                    ),
                  ),
                  child: Text(
                    widget.badge!,
                    style: AppTypography.labelSmall.copyWith(
                      color: widget.isActive
                          ? (widget.isDark
                                ? AppColors.accent
                                : AppColors.primary)
                          : (AppColors.textSecondary),
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter({
    required this.isDark,
    required this.isOnline,
    required this.onToggleTheme,
  });

  final bool isDark;
  final bool isOnline;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final statusColor = isOnline ? AppColors.success : AppColors.warning;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: AppDimensions.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.textPrimary.withValues(alpha: 0.04)
                  : AppColors.textPrimary.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Text(
                    isOnline ? DeckText.statusOnline : DeckText.statusOffline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.sm),
        Tooltip(
          message: isDark
              ? DeckText.switchToLightTheme
              : DeckText.switchToDarkTheme,
          child: PressableScale(
            onTap: onToggleTheme,
            child: Container(
              width: AppDimensions.minTouchTarget,
              height: AppDimensions.minTouchTarget,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.textPrimary.withValues(alpha: 0.05)
                    : AppColors.textPrimary.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                size: 20,
                color: isDark ? AppColors.accent : AppColors.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
