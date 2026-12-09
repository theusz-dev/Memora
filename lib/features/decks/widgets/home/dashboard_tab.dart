import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ai/deepseek_key_store.dart';
import '../../../../core/backend/gateway_providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_state.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../backup/widgets/backup_reminder_card.dart';
import '../../../drive_sync/widgets/drive_sync_panel.dart';
import '../../../settings/widgets/missing_api_key_card.dart';
import '../../../stats/widgets/study_stats_card.dart';
import '../../deck_model.dart';
import '../../deck_repository.dart';
import '../../deck_text.dart';
import 'empty_focus_card.dart';
import 'focus_deck_card.dart';
import 'recent_deck_tile.dart';

class DashboardTab extends ConsumerWidget {
  const DashboardTab({
    super.key,
    required this.isDark,
    required this.onCreateDeck,
    required this.onOpenDecksTab,
    required this.onOpenProfileTab,
  });

  final bool isDark;
  final VoidCallback onCreateDeck;
  final VoidCallback onOpenDecksTab;
  final VoidCallback onOpenProfileTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decksAsync = ref.watch(
      decksPageProvider(AppConstants.kLocalPageSize),
    );

    if (Responsive.isWebDesktop(context)) {
      return _buildWebDesktop(context, ref, decksAsync);
    }

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Responsive.constrainedContent(
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DashboardHeader(
                    isDark: isDark,
                    onOpenProfileTab: onOpenProfileTab,
                  ),
                  const SizedBox(height: AppDimensions.xxl),
                  if (ref.watch(deckTransferConfiguredProvider)) ...[
                    DriveSyncPanel(isDark: isDark),
                    const SizedBox(height: AppDimensions.lg),
                  ],
                  decksAsync.when(
                    loading: () => const LoadingState(),
                    error: (_, __) =>
                        const ErrorState(message: DeckText.loadError),
                    data: (decks) {
                      final hasDecks = decks.isNotEmpty;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          hasDecks
                              ? FocusDeckCard(deck: decks.first, isDark: isDark)
                              : EmptyFocusCard(
                                  isDark: isDark,
                                  onCreateDeck: onCreateDeck,
                                ),
                          const SizedBox(height: AppDimensions.xxl),
                          const MissingApiKeyCard(),
                          const SizedBox(height: AppDimensions.lg),
                          const BackupReminderCard(),
                          if (hasDecks) ...[
                            const SizedBox(height: AppDimensions.lg),
                            StudyStatsCard(isDark: isDark),
                            const SizedBox(height: AppDimensions.xxl),
                            _RecentDecksHeader(
                              isDark: isDark,
                              onOpenDecksTab: onOpenDecksTab,
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            _RecentDecksList(isDark: isDark, decks: decks),
                            const SizedBox(height: AppDimensions.xxl),
                            NeonButton(
                              label: DeckText.createAiDeck,
                              subtitle: DeckText.aiDeckCaption,
                              icon: Icons.auto_awesome,
                              onPressed: onCreateDeck,
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWebDesktop(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<DeckModel>> decksAsync,
  ) {
    final isDriveConfigured = ref.watch(deckTransferConfiguredProvider);
    final isMissingKey = ref.watch(deepSeekKeyProvider) == null;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Responsive.constrainedWebContent(
            child: Padding(
              padding: Responsive.webPagePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WebDashboardHeader(
                    isDark: isDark,
                    onOpenDecksTab: onOpenDecksTab,
                    onOpenProfileTab: onOpenProfileTab,
                  ),
                  const SizedBox(height: AppDimensions.xxl),
                  decksAsync.when(
                    loading: () => const LoadingState(),
                    error: (_, __) =>
                        const ErrorState(message: DeckText.loadError),
                    data: (decks) {
                      final hasDecks = decks.isNotEmpty;

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                hasDecks
                                    ? FocusDeckCard(
                                        deck: decks.first,
                                        isDark: isDark,
                                      )
                                    : EmptyFocusCard(
                                        isDark: isDark,
                                        onCreateDeck: onCreateDeck,
                                      ),
                                if (hasDecks) ...[
                                  const SizedBox(height: AppDimensions.xxl),
                                  _RecentDecksHeader(
                                    isDark: isDark,
                                    onOpenDecksTab: onOpenDecksTab,
                                  ),
                                  const SizedBox(height: AppDimensions.sm),
                                  _RecentDecksList(
                                    isDark: isDark,
                                    decks: decks,
                                    maxItems: 5,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppDimensions.xxl),
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (isDriveConfigured) ...[
                                  DriveSyncPanel(isDark: isDark),
                                  const SizedBox(height: AppDimensions.lg),
                                ],
                                if (isMissingKey) ...[
                                  const MissingApiKeyCard(),
                                  const SizedBox(height: AppDimensions.lg),
                                ],
                                const BackupReminderCard(),
                                if (hasDecks) ...[
                                  const SizedBox(height: AppDimensions.lg),
                                  StudyStatsCard(isDark: isDark),
                                  const SizedBox(height: AppDimensions.lg),
                                  NeonButton(
                                    label: DeckText.createAiDeck,
                                    subtitle: DeckText.aiDeckCaption,
                                    icon: Icons.auto_awesome,
                                    onPressed: onCreateDeck,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppDimensions.xxxl),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.isDark,
    required this.onOpenProfileTab,
  });

  final bool isDark;
  final VoidCallback onOpenProfileTab;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary.withValues(alpha: 0.35),
                    AppColors.accent.withValues(alpha: 0.2),
                  ],
                ),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(color: AppColors.glowAlpha(0.35), blurRadius: 16),
                ],
              ),
              child: Icon(
                Icons.bolt_rounded,
                color: AppColors.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DeckText.title,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  _greeting(),
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        IconButton(
          style: IconButton.styleFrom(
            backgroundColor: isDark
                ? AppColors.surfaceMuted.withValues(alpha: 0.6)
                : AppColors.surface.withValues(alpha: 0.8),
            side: BorderSide(color: AppColors.border),
          ),
          icon: Icon(
            Icons.account_circle_outlined,
            color: isDark ? AppColors.accent : AppColors.primary,
            size: 24,
          ),
          onPressed: onOpenProfileTab,
        ),
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return DeckText.goodMorning;
    }
    if (hour >= 12 && hour < 18) {
      return DeckText.goodAfternoon;
    }
    return DeckText.goodEvening;
  }
}

class _RecentDecksHeader extends StatelessWidget {
  const _RecentDecksHeader({
    required this.isDark,
    required this.onOpenDecksTab,
  });

  final bool isDark;
  final VoidCallback onOpenDecksTab;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          DeckText.recentDecks,
          style: AppTypography.headingMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: onOpenDecksTab,
          child: Text(
            DeckText.seeAll,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.accent,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _WebDashboardHeader extends StatelessWidget {
  const _WebDashboardHeader({
    required this.isDark,
    required this.onOpenDecksTab,
    required this.onOpenProfileTab,
  });

  final bool isDark;
  final VoidCallback onOpenDecksTab;
  final VoidCallback onOpenProfileTab;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DeckText.dashboard.toUpperCase(),
              style: AppTypography.labelSmall.copyWith(
                color: isDark ? AppColors.accent : AppColors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Text(
              _greeting(),
              style: AppTypography.displayLarge.copyWith(
                color: AppColors.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AppDimensions.minTouchTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.lg,
                ),
                foregroundColor: AppColors.textPrimary,
                side: BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
              ),
              onPressed: onOpenDecksTab,
              icon: const Icon(Icons.style_outlined, size: 18),
              label: const Text(DeckText.decks),
            ),
            const SizedBox(width: AppDimensions.sm),
            IconButton(
              style: IconButton.styleFrom(
                minimumSize: const Size.square(AppDimensions.minTouchTarget),
                backgroundColor: isDark
                    ? AppColors.surfaceMuted.withValues(alpha: 0.6)
                    : AppColors.surface.withValues(alpha: 0.8),
                side: BorderSide(color: AppColors.border),
              ),
              icon: Icon(
                Icons.account_circle_outlined,
                color: isDark ? AppColors.accent : AppColors.primary,
                size: 24,
              ),
              onPressed: onOpenProfileTab,
            ),
          ],
        ),
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return DeckText.goodMorning;
    }
    if (hour >= 12 && hour < 18) {
      return DeckText.goodAfternoon;
    }
    return DeckText.goodEvening;
  }
}

class _RecentDecksList extends StatelessWidget {
  const _RecentDecksList({
    required this.isDark,
    required this.decks,
    this.maxItems = 3,
  });

  final bool isDark;
  final List<DeckModel> decks;
  final int maxItems;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: decks
          .take(maxItems)
          .map((deck) => RecentDeckTile(deck: deck, isDark: isDark))
          .toList(),
    );
  }
}
