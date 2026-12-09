import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/glass_search_field.dart';
import '../../../../core/widgets/loading_state.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../deck_model.dart';
import '../../deck_repository.dart';
import '../../deck_text.dart';
import 'library_deck_card.dart';

class DecksLibraryTab extends ConsumerStatefulWidget {
  const DecksLibraryTab({
    super.key,
    required this.isDark,
    required this.onCreateDeck,
    required this.onEditDeck,
    required this.onDeleteDeck,
  });

  final bool isDark;
  final VoidCallback onCreateDeck;
  final ValueChanged<DeckModel> onEditDeck;
  final ValueChanged<DeckModel> onDeleteDeck;

  @override
  ConsumerState<DecksLibraryTab> createState() => _DecksLibraryTabState();
}

class _DecksLibraryTabState extends ConsumerState<DecksLibraryTab> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  var _searchQuery = '';
  var _visibleDeckLimit = AppConstants.kLocalPageSize;
  var _hasMoreDecks = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreDecksIfNeeded);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_loadMoreDecksIfNeeded);
    _scrollController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decksAsync = ref.watch(decksPageProvider(_visibleDeckLimit));
    if (Responsive.isWebDesktop(context)) {
      return _buildWebDesktop(context, decksAsync);
    }

    final width = MediaQuery.sizeOf(context).width;
    final isTabletOrDesktop = width >= 600;

    return CustomScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.lg,
            AppDimensions.xl,
            AppDimensions.xl,
          ),
          sliver: SliverToBoxAdapter(
            child: GlassSearchField(
              isDark: widget.isDark,
              controller: _searchController,
              hintText: DeckText.searchDecks,
              hasQuery: _searchQuery.isNotEmpty,
              onClear: _clearSearch,
            ),
          ),
        ),
        ...decksAsync.when(
          loading: () => [
            const SliverFillRemaining(
              hasScrollBody: false,
              child: LoadingState(),
            ),
          ],
          error: (_, __) => [
            const SliverFillRemaining(
              hasScrollBody: true,
              child: ErrorState(message: DeckText.loadError),
            ),
          ],
          data: (decks) {
            final filteredDecks = decks.where(_matchesSearch).toList();
            _hasMoreDecks = decks.length >= _visibleDeckLimit;

            if (filteredDecks.isEmpty) {
              return [
                SliverFillRemaining(
                  hasScrollBody: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.xl,
                    ),
                    child: _searchQuery.isNotEmpty
                        ? Center(
                            child: Text(
                              DeckText.noDecksFound,
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : EmptyState(
                            title: DeckText.emptyTitle,
                            message: DeckText.emptyMessage,
                            actionLabel: DeckText.newDeck,
                            actionIcon: Icons.add_rounded,
                            compactAction: true,
                            onAction: widget.onCreateDeck,
                          ),
                  ),
                ),
              ];
            }

            if (isTabletOrDesktop) {
              return [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.xl,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppDimensions.lg,
                          mainAxisSpacing: AppDimensions.sm,
                          childAspectRatio: 2.0,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final deck = filteredDecks[index];
                      return LibraryDeckCard(
                        deck: deck,
                        isDark: widget.isDark,
                        onEdit: () => widget.onEditDeck(deck),
                        onDelete: () => widget.onDeleteDeck(deck),
                      );
                    }, childCount: filteredDecks.length),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ];
            }

            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.xl,
                ),
                sliver: SliverList.builder(
                  itemCount: filteredDecks.length,
                  itemBuilder: (context, index) {
                    final deck = filteredDecks[index];
                    return LibraryDeckCard(
                      deck: deck,
                      isDark: widget.isDark,
                      onEdit: () => widget.onEditDeck(deck),
                      onDelete: () => widget.onDeleteDeck(deck),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ];
          },
        ),
      ],
    );
  }

  Widget _buildWebDesktop(
    BuildContext context,
    AsyncValue<List<DeckModel>> decksAsync,
  ) {
    final basePadding = Responsive.webPagePadding(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = math.min(
          constraints.maxWidth - basePadding.horizontal,
          Responsive.webContentMaxWidth,
        );
        final sidePadding = math.max(
          basePadding.left,
          (constraints.maxWidth - contentWidth) / 2,
        );
        final columns = contentWidth >= 880 ? 3 : 2;
        final totalCount = decksAsync.maybeWhen(
          data: (decks) => decks.length,
          orElse: () => null,
        );

        return CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                sidePadding,
                basePadding.top,
                sidePadding,
                AppDimensions.xxl,
              ),
              sliver: SliverToBoxAdapter(
                child: _WebLibraryHeader(
                  isDark: widget.isDark,
                  deckCount: totalCount,
                  searchController: _searchController,
                  hasQuery: _searchQuery.isNotEmpty,
                  onClearSearch: _clearSearch,
                  onCreateDeck: widget.onCreateDeck,
                ),
              ),
            ),
            ...decksAsync.when(
              loading: () => [
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingState(),
                ),
              ],
              error: (_, __) => [
                const SliverFillRemaining(
                  hasScrollBody: true,
                  child: ErrorState(message: DeckText.loadError),
                ),
              ],
              data: (decks) {
                final filteredDecks = decks.where(_matchesSearch).toList();
                _hasMoreDecks = decks.length >= _visibleDeckLimit;

                if (filteredDecks.isEmpty) {
                  return [
                    SliverFillRemaining(
                      hasScrollBody: true,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: sidePadding),
                        child: _searchQuery.isNotEmpty
                            ? Center(
                                child: Text(
                                  DeckText.noDecksFound,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            : EmptyState(
                                title: DeckText.emptyTitle,
                                message: DeckText.emptyMessage,
                                actionLabel: DeckText.newDeck,
                                actionIcon: Icons.add_rounded,
                                compactAction: true,
                                onAction: widget.onCreateDeck,
                              ),
                      ),
                    ),
                  ];
                }

                return [
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: sidePadding),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: AppDimensions.lg,
                        mainAxisSpacing: AppDimensions.lg,
                        mainAxisExtent: 204,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final deck = filteredDecks[index];
                        return LibraryDeckCard(
                          deck: deck,
                          isDark: widget.isDark,
                          bottomMargin: 0,
                          alignFooter: true,
                          onEdit: () => widget.onEditDeck(deck),
                          onDelete: () => widget.onDeleteDeck(deck),
                        );
                      }, childCount: filteredDecks.length),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppDimensions.huge),
                  ),
                ];
              },
            ),
          ],
        );
      },
    );
  }

  bool _matchesSearch(DeckModel deck) {
    final titleMatch = deck.title.toLowerCase().contains(_searchQuery);
    final descMatch =
        deck.description?.toLowerCase().contains(_searchQuery) ?? false;
    return titleMatch || descMatch;
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _loadMoreDecksIfNeeded() {
    if (!_hasMoreDecks || !_scrollController.hasClients) {
      return;
    }

    if (_scrollController.position.extentAfter > 360) {
      return;
    }

    setState(() => _visibleDeckLimit += AppConstants.kLocalPageSize);
  }
}

class _WebLibraryHeader extends StatelessWidget {
  const _WebLibraryHeader({
    required this.isDark,
    required this.deckCount,
    required this.searchController,
    required this.hasQuery,
    required this.onClearSearch,
    required this.onCreateDeck,
  });

  final bool isDark;
  final int? deckCount;
  final TextEditingController searchController;
  final bool hasQuery;
  final VoidCallback onClearSearch;
  final VoidCallback onCreateDeck;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompactRow = constraints.maxWidth < 760;

        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DeckText.subtitle.toUpperCase(),
              style: AppTypography.labelSmall.copyWith(
                color: isDark ? AppColors.accent : AppColors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppDimensions.md,
              runSpacing: AppDimensions.xs,
              children: [
                Text(
                  DeckText.title,
                  style: AppTypography.displayLarge.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if (deckCount != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.md,
                      vertical: AppDimensions.xs,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceMuted.withValues(alpha: 0.7)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusFull,
                      ),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      DeckText.decksCount(deckCount!),
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );

        final searchField = GlassSearchField(
          isDark: isDark,
          controller: searchController,
          hintText: DeckText.searchDecks,
          hasQuery: hasQuery,
          onClear: onClearSearch,
        );

        final createButton = PressableScale(
          onTap: onCreateDeck,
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
                  DeckText.newDeck,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );

        if (isCompactRow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: AppDimensions.md),
                  createButton,
                ],
              ),
              const SizedBox(height: AppDimensions.lg),
              searchField,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: AppDimensions.xl),
            SizedBox(width: 300, child: searchField),
            const SizedBox(width: AppDimensions.md),
            createButton,
          ],
        );
      },
    );
  }
}
