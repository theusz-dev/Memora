import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../../../core/widgets/glass_search_field.dart';
import '../../../core/widgets/loading_state.dart';
import '../../../core/widgets/pressable_scale.dart';
import '../../cards/card_model.dart';
import '../../cards/card_text.dart';
import '../../cards/widgets/card_list_item.dart';
import '../deck_card_counts_provider.dart';
import '../deck_model.dart';
import '../deck_text.dart';

/// Layout em 2 colunas da tela de detalhes do deck, exibido apenas no Web
/// desktop (>= 840px).
class DeckWebBody extends StatelessWidget {
  const DeckWebBody({
    super.key,
    required this.deck,
    required this.countsAsync,
    required this.cardsAsync,
    required this.isDark,
    required this.scrollController,
    required this.searchController,
    required this.searchQuery,
    required this.visibleCardLimit,
    required this.heroCard,
    required this.quickActions,
    required this.settingsMenu,
    required this.onBack,
    required this.onClearSearch,
    required this.onAddCard,
    required this.onImportCards,
    required this.onEditCard,
    required this.onDeleteCard,
    required this.onHasMoreCardsChanged,
  });

  final DeckModel deck;
  final AsyncValue<DeckCardCounts> countsAsync;
  final AsyncValue<List<CardModel>> cardsAsync;
  final bool isDark;
  final ScrollController scrollController;
  final TextEditingController searchController;
  final String searchQuery;
  final int visibleCardLimit;
  final Widget heroCard;
  final Widget quickActions;
  final Widget settingsMenu;
  final VoidCallback onBack;
  final VoidCallback onClearSearch;
  final VoidCallback onAddCard;
  final VoidCallback onImportCards;
  final ValueChanged<CardModel> onEditCard;
  final ValueChanged<CardModel> onDeleteCard;
  final ValueChanged<bool> onHasMoreCardsChanged;

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.webPagePadding(context);

    return Responsive.constrainedWebContent(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          padding.left,
          AppDimensions.lg,
          padding.right,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DeckWebTopBar(
              deckTitle: deck.title,
              isDark: isDark,
              settingsMenu: settingsMenu,
              onBack: onBack,
              onAddCard: onAddCard,
              onImportCards: onImportCards,
            ),
            const SizedBox(height: AppDimensions.xl),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final sidebarWidth = constraints.maxWidth >= 1040
                      ? 360.0
                      : 310.0;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: sidebarWidth,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            bottom: AppDimensions.xxxl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              heroCard,
                              const SizedBox(height: AppDimensions.lg),
                              quickActions,
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.xxl),
                      Expanded(
                        child: _DeckCardsColumn(
                          countsAsync: countsAsync,
                          cardsAsync: cardsAsync,
                          isDark: isDark,
                          scrollController: scrollController,
                          searchController: searchController,
                          searchQuery: searchQuery,
                          visibleCardLimit: visibleCardLimit,
                          onClearSearch: onClearSearch,
                          onAddCard: onAddCard,
                          onEditCard: onEditCard,
                          onDeleteCard: onDeleteCard,
                          onHasMoreCardsChanged: onHasMoreCardsChanged,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeckWebTopBar extends StatelessWidget {
  const _DeckWebTopBar({
    required this.deckTitle,
    required this.isDark,
    required this.settingsMenu,
    required this.onBack,
    required this.onAddCard,
    required this.onImportCards,
  });

  final String deckTitle;
  final bool isDark;
  final Widget settingsMenu;
  final VoidCallback onBack;
  final VoidCallback onAddCard;
  final VoidCallback onImportCards;

  @override
  Widget build(BuildContext context) {
    final secondaryColor = AppColors.textSecondary;

    return Row(
      children: [
        PressableScale(
          onTap: onBack,
          child: Container(
            height: AppDimensions.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.surfaceMuted.withValues(alpha: 0.6)
                  : AppColors.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  DeckText.backToDecks,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.md),
        Icon(Icons.chevron_right_rounded, size: 18, color: secondaryColor),
        const SizedBox(width: AppDimensions.xs),
        Expanded(
          child: Text(
            deckTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyMedium.copyWith(
              color: secondaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.md),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppDimensions.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
            foregroundColor: AppColors.textPrimary,
            side: BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
          ),
          onPressed: onImportCards,
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: const Text(CardText.importJson),
        ),
        const SizedBox(width: AppDimensions.sm),
        PressableScale(
          onTap: onAddCard,
          child: Container(
            height: AppDimensions.minTouchTarget,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: AppColors.onPrimary, size: 20),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  CardText.newCard,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppDimensions.xs),
        settingsMenu,
      ],
    );
  }
}

class _DeckCardsColumn extends StatelessWidget {
  const _DeckCardsColumn({
    required this.countsAsync,
    required this.cardsAsync,
    required this.isDark,
    required this.scrollController,
    required this.searchController,
    required this.searchQuery,
    required this.visibleCardLimit,
    required this.onClearSearch,
    required this.onAddCard,
    required this.onEditCard,
    required this.onDeleteCard,
    required this.onHasMoreCardsChanged,
  });

  final AsyncValue<DeckCardCounts> countsAsync;
  final AsyncValue<List<CardModel>> cardsAsync;
  final bool isDark;
  final ScrollController scrollController;
  final TextEditingController searchController;
  final String searchQuery;
  final int visibleCardLimit;
  final VoidCallback onClearSearch;
  final VoidCallback onAddCard;
  final ValueChanged<CardModel> onEditCard;
  final ValueChanged<CardModel> onDeleteCard;
  final ValueChanged<bool> onHasMoreCardsChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 520;
            final titleRow = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DeckText.yourCards,
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                countsAsync.maybeWhen(
                  data: (counts) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: AppDimensions.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusFull,
                      ),
                      border: Border.all(
                        color: isDark
                            ? AppColors.textPrimary.withValues(alpha: 0.08)
                            : AppColors.textPrimary.withValues(alpha: 0.06),
                      ),
                    ),
                    child: Text(
                      '${counts.total} Cards',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            );

            final searchField = GlassSearchField(
              isDark: isDark,
              controller: searchController,
              hintText: DeckText.searchCards,
              hasQuery: searchQuery.isNotEmpty,
              onClear: onClearSearch,
            );

            if (isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  titleRow,
                  const SizedBox(height: AppDimensions.md),
                  searchField,
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: titleRow),
                const SizedBox(width: AppDimensions.lg),
                SizedBox(width: 280, child: searchField),
              ],
            );
          },
        ),
        const SizedBox(height: AppDimensions.lg),
        Expanded(
          child: cardsAsync.when(
            loading: () => const LoadingState(),
            error: (_, __) => const ErrorState(message: CardText.loadError),
            data: (items) {
              final filteredCards = items.where((card) {
                if (searchQuery.isEmpty) return true;
                return card.front.toLowerCase().contains(searchQuery) ||
                    card.back.toLowerCase().contains(searchQuery);
              }).toList();

              onHasMoreCardsChanged(items.length >= visibleCardLimit);

              if (filteredCards.isEmpty) {
                return searchQuery.isNotEmpty
                    ? Center(
                        child: Text(
                          DeckText.noCardsMatchSearch,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : EmptyState(
                        title: CardText.emptyTitle,
                        message: CardText.emptyMessage,
                        actionLabel: CardText.addCards,
                        compactAction: true,
                        onAction: onAddCard,
                      );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final useTwoColumns = constraints.maxWidth >= 600;
                  if (useTwoColumns) {
                    return GridView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.only(
                        bottom: AppDimensions.huge,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppDimensions.md,
                            mainAxisSpacing: AppDimensions.md,
                            mainAxisExtent: 184,
                          ),
                      itemCount: filteredCards.length,
                      itemBuilder: (context, index) {
                        final card = filteredCards[index];
                        return CardListItem(
                          card: card,
                          compactGrid: true,
                          onEdit: () => onEditCard(card),
                          onDelete: () => onDeleteCard(card),
                        );
                      },
                    );
                  }

                  return ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.only(bottom: AppDimensions.huge),
                    itemCount: filteredCards.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppDimensions.md),
                    itemBuilder: (context, index) {
                      final card = filteredCards[index];
                      return CardListItem(
                        card: card,
                        onEdit: () => onEditCard(card),
                        onDelete: () => onDeleteCard(card),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
