import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:barcode_widget/barcode_widget.dart';
import '../../../../domain/models/card.dart';
import 'package:fcard/ui/core/theme.dart';
import 'package:fcard/ui/core/card_utils.dart';
import '../view_models/cards_view_model.dart';
import '../../card_detail/views/card_detail_view.dart';
import '../../scanner/views/scanner_view.dart';
import '../../settings/views/settings_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _viewType = 'stack';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CardsViewModel>().loadGroups();
      context.read<CardsViewModel>().loadCards();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CardsViewModel>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, viewModel, isDark),
            _buildCategoryTabs(viewModel),
            _buildControls(viewModel),
            Expanded(
              child: viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : viewModel.cards.isEmpty
                      ? _buildEmptyState(context)
                      : _buildCardLayout(viewModel),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFAB(context),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ScannerView()),
        );
      },
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space2XL),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E9BFF), AppTheme.primaryBlue],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryBlue.withValues(alpha: 0.45),
              blurRadius: 24,
              offset: const Offset(0, 10),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.add_rounded, color: Colors.white, size: 22),
            const SizedBox(width: AppTheme.spaceSM),
            Text(
              'Kart Ekle',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, CardsViewModel viewModel, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.spaceXL, AppTheme.spaceLG, AppTheme.spaceLG, AppTheme.spaceMD),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'F-Card',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              _buildSettingsButton(context, isDark),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMD),
          _buildSearchBar(viewModel, isDark),
        ],
      ),
    );
  }

  Widget _buildSettingsButton(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SettingsView()),
        );
      },
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Icon(
          Icons.settings_outlined,
          size: 20,
          color: isDark ? Colors.white70 : Colors.black54,
        ),
      ),
    );
  }

  Widget _buildSearchBar(CardsViewModel viewModel, bool isDark) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.06),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppTheme.spaceMD),
          Icon(
            Icons.search_rounded,
            color: AppTheme.textSecondary,
            size: 18,
          ),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: viewModel.setSearchQuery,
              style: GoogleFonts.inter(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Kart Ara...',
                hintStyle: GoogleFonts.inter(
                  color: AppTheme.textSecondary,
                  fontSize: 15,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                viewModel.setSearchQuery('');
              },
              child: Padding(
                padding: const EdgeInsets.only(right: AppTheme.spaceMD),
                child: Icon(
                  Icons.cancel_rounded,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(CardsViewModel viewModel) {
    final groups = [
      {'id': null, 'label': 'Tümü'},
      ...viewModel.groups.map((g) => {'id': g.id, 'label': g.id}),
    ];

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceXL),
        itemCount: groups.length,
        itemBuilder: (context, index) {
          final group = groups[index];
          final id = group['id'];
          final label = group['label'] as String;
          final isSelected = viewModel.selectedGroupId == id;
          final isDark = Theme.of(context).brightness == Brightness.dark;

          return GestureDetector(
            onTap: () => viewModel.selectGroup(id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: AppTheme.spaceSM),
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMD),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryBlue
                    : isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: isSelected
                    ? null
                    : Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06),
                        width: 0.5,
                      ),
              ),
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : isDark
                          ? Colors.white60
                          : Colors.black54,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildControls(CardsViewModel viewModel) {
    if (viewModel.isSelectionMode) {
      return _buildSelectionControls(viewModel);
    }
    return _buildNormalControls(viewModel);
  }

  Widget _buildSelectionControls(CardsViewModel viewModel) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceXL,
        vertical: AppTheme.spaceSM,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${viewModel.selectedCardIds.length} kart seçildi',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryBlue,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _selectionActionButton(
                icon: Icons.label_outline_rounded,
                color: AppTheme.primaryBlue,
                tooltip: 'Gruba Ekle',
                onPressed: viewModel.groups.isEmpty
                    ? null
                    : () => _showBulkGroupAssignDialog(context, viewModel),
              ),
              _selectionActionButton(
                icon: Icons.archive_outlined,
                color: AppTheme.warningOrange,
                tooltip: 'Arşivle',
                onPressed: () => _showBulkArchiveDialog(context, viewModel),
              ),
              _selectionActionButton(
                icon: Icons.delete_outline_rounded,
                color: AppTheme.errorRed,
                tooltip: 'Sil',
                onPressed: () => _showBulkDeleteDialog(context, viewModel),
              ),
              _selectionActionButton(
                icon: Icons.close_rounded,
                color: AppTheme.textSecondary,
                tooltip: 'İptal',
                onPressed: viewModel.toggleSelectionMode,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _selectionActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            icon,
            size: 22,
            color: onPressed == null ? color.withValues(alpha: 0.3) : color,
          ),
        ),
      ),
    );
  }

  Widget _buildNormalControls(CardsViewModel viewModel) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceXL,
        AppTheme.spaceSM,
        AppTheme.spaceLG,
        AppTheme.spaceXS,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Sort control
          Row(
            children: [
              _buildSortButton(viewModel, isDark),
              const SizedBox(width: AppTheme.spaceSM),
              GestureDetector(
                onTap: viewModel.toggleSortDirection,
                child: AnimatedRotation(
                  turns: viewModel.isAscending ? 0 : 0.5,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.arrow_upward_rounded,
                    size: 16,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          // View + selection controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildViewToggle(Icons.view_agenda_outlined, 'stack', isDark),
              _buildViewToggle(Icons.grid_view_outlined, 'grid', isDark),
              _buildViewToggle(Icons.view_list_outlined, 'list', isDark),
              const SizedBox(width: AppTheme.spaceSM),
              GestureDetector(
                onTap: viewModel.toggleSelectionMode,
                child: Icon(
                  Icons.checklist_rtl_outlined,
                  size: 20,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSortButton(CardsViewModel viewModel, bool isDark) {
    String sortLabel;
    switch (viewModel.sortCriterion) {
      case SortCriterion.dateAdded:
        sortLabel = 'Son Eklenen';
        break;
      case SortCriterion.alpha:
        sortLabel = 'A-Z';
        break;
      case SortCriterion.lastUsed:
        sortLabel = 'Son Kullanılan';
        break;
    }

    return PopupMenuButton<SortCriterion>(
      onSelected: viewModel.setSortCriterion,
      offset: const Offset(0, 36),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMD,
          vertical: AppTheme.spaceXS + 2,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.06),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort_rounded, size: 14, color: AppTheme.textSecondary),
            const SizedBox(width: AppTheme.spaceXS + 2),
            Text(
              sortLabel,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(width: AppTheme.spaceXS),
            Icon(Icons.expand_more_rounded, size: 14, color: AppTheme.textSecondary),
          ],
        ),
      ),
      itemBuilder: (context) => [
        _sortMenuItem(SortCriterion.dateAdded, 'Son Eklenen', viewModel.sortCriterion),
        _sortMenuItem(SortCriterion.alpha, 'A-Z', viewModel.sortCriterion),
        _sortMenuItem(SortCriterion.lastUsed, 'Son Kullanılan', viewModel.sortCriterion),
      ],
    );
  }

  PopupMenuItem<SortCriterion> _sortMenuItem(
    SortCriterion value,
    String label,
    SortCriterion current,
  ) {
    final isActive = value == current;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          if (isActive)
            const Icon(Icons.check_rounded, size: 16, color: AppTheme.primaryBlue)
          else
            const SizedBox(width: 16),
          const SizedBox(width: AppTheme.spaceSM),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              color: isActive ? AppTheme.primaryBlue : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewToggle(IconData icon, String type, bool isDark) {
    final isActive = _viewType == type;
    return GestureDetector(
      onTap: () => setState(() => _viewType = type),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceXS + 2),
        child: Icon(
          icon,
          size: 20,
          color: isActive ? AppTheme.primaryBlue : AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space3XL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  width: 0.5,
                ),
              ),
              child: Icon(
                Icons.credit_card_outlined,
                size: 40,
                color: AppTheme.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: AppTheme.space2XL),
            Text(
              'Henüz Kart Yok',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'Sadakat kartlarınızı dijitalleştirmek için aşağıdaki butona dokunun.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardLayout(CardsViewModel viewModel) {
    switch (_viewType) {
      case 'grid':
        return _buildGridLayout(viewModel);
      case 'list':
        return _buildListLayout(viewModel);
      case 'stack':
      default:
        return _buildStackLayout(viewModel);
    }
  }

  Widget _buildStackLayout(CardsViewModel viewModel) {
    return DragAndDropReorderList(
      cards: viewModel.cards,
      cardHeight: 196.0,
      headerHeight: 68.0,
      onReorder: viewModel.reorderCardsInMemory,
      onTap: (card) => _openCardDetail(context, card),
      isSelectionMode: viewModel.isSelectionMode,
      selectedIds: viewModel.selectedCardIds,
      onToggleSelection: viewModel.toggleCardSelection,
    );
  }

  Widget _buildGridLayout(CardsViewModel viewModel) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceXL,
        AppTheme.spaceLG,
        AppTheme.spaceXL,
        100,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.1,
        crossAxisSpacing: AppTheme.spaceMD,
        mainAxisSpacing: AppTheme.spaceMD,
      ),
      itemCount: viewModel.cards.length,
      itemBuilder: (context, index) {
        final card = viewModel.cards[index];
        final isSelected = viewModel.selectedCardIds.contains(card.id);
        final baseColor = Color(card.headerColor);
        final textColor = getContrastColor(card.headerColor);

        return GestureDetector(
          onTap: () {
            if (viewModel.isSelectionMode) {
              viewModel.toggleCardSelection(card.id!);
            } else {
              _openCardDetail(context, card);
            }
          },
          onLongPress: () {
            if (!viewModel.isSelectionMode) {
              viewModel.toggleSelectionMode();
              viewModel.toggleCardSelection(card.id!);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: AppTheme.cardGradient(baseColor),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(
                color: isSelected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.15),
                width: isSelected ? 2.5 : 0.5,
              ),
              boxShadow: AppTheme.shadowColoredCard(baseColor),
            ),
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        card.store,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (card.starStatus)
                      Icon(Icons.star_rounded, color: Colors.amber.shade300, size: 15),
                  ],
                ),
                Center(
                  child: RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSM,
                        vertical: AppTheme.spaceXS + 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                      ),
                      child: BarcodeWidget(
                        barcode: getBarcodeType(card.barcodeType),
                        data: card.cardId,
                        width: is2DBarcode(card.barcodeType) ? 44 : double.infinity,
                        height: 44,
                        drawText: false,
                        color: Colors.black,
                        errorBuilder: (context, error) => BarcodeWidget(
                          barcode: Barcode.code128(),
                          data: card.cardId,
                          width: double.infinity,
                          height: 44,
                          drawText: false,
                          color: Colors.black,
                          errorBuilder: (context, err) => Center(
                            child: Text(
                              card.cardId,
                              style: GoogleFonts.inter(
                                fontSize: 8,
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        card.cardId,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: textColor.withValues(alpha: 0.7),
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (card.balance != '0') ...[
                      const SizedBox(width: AppTheme.spaceXS),
                      Text(
                        '${card.balance} ${card.balanceType ?? ''}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                        maxLines: 1,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListLayout(CardsViewModel viewModel) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceXL,
        AppTheme.spaceSM,
        AppTheme.spaceXL,
        100,
      ),
      itemCount: viewModel.cards.length,
      itemBuilder: (context, index) {
        final card = viewModel.cards[index];
        final isSelected = viewModel.selectedCardIds.contains(card.id);
        final baseColor = Color(card.headerColor);

        return GestureDetector(
          onTap: () {
            if (viewModel.isSelectionMode) {
              viewModel.toggleCardSelection(card.id!);
            } else {
              _openCardDetail(context, card);
            }
          },
          onLongPress: () {
            if (!viewModel.isSelectionMode) {
              viewModel.toggleSelectionMode();
              viewModel.toggleCardSelection(card.id!);
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: AppTheme.spaceSM),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceLG,
              vertical: AppTheme.spaceMD,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusLG),
              border: Border.all(
                color: isSelected
                    ? AppTheme.primaryBlue
                    : isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : Colors.black.withValues(alpha: 0.06),
                width: isSelected ? 1.5 : 0.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: AppTheme.cardGradient(baseColor),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    card.store.isNotEmpty ? card.store[0].toUpperCase() : 'C',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w800,
                      color: getContrastColor(card.headerColor),
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spaceMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.store,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        card.cardId,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (card.balance != '0') ...[
                  Text(
                    '${card.balance} ${card.balanceType ?? ''}',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceSM),
                ],
                Icon(
                  card.starStatus ? Icons.star_rounded : Icons.star_border_rounded,
                  color: card.starStatus ? Colors.amber.shade400 : AppTheme.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openCardDetail(BuildContext context, LoyaltyCard card) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CardDetailView(cardId: card.id!),
      ),
    );
  }

  void _showBulkArchiveDialog(BuildContext context, CardsViewModel viewModel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Toplu Arşivle'),
        content: Text('${viewModel.selectedCardIds.length} adet kart arşivlensin mi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              viewModel.bulkArchive(true);
              Navigator.pop(context);
            },
            child: const Text('Arşivle'),
          ),
        ],
      ),
    );
  }

  void _showBulkGroupAssignDialog(BuildContext context, CardsViewModel viewModel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gruba Ekle'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: viewModel.groups.length,
            itemBuilder: (context, index) {
              final group = viewModel.groups[index];
              return ListTile(
                leading: const Icon(Icons.label_outline_rounded),
                title: Text(group.id),
                onTap: () {
                  viewModel.bulkAssignGroup(group.id);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
        ],
      ),
    );
  }

  void _showBulkDeleteDialog(BuildContext context, CardsViewModel viewModel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Toplu Sil'),
        content: Text(
          '${viewModel.selectedCardIds.length} adet kartı tamamen silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              viewModel.bulkDelete();
              Navigator.pop(context);
            },
            child: const Text(
              'Sil',
              style: TextStyle(color: AppTheme.errorRed),
            ),
          ),
        ],
      ),
    );
  }
}

// Wallet-style overlapping reorderable list
class DragAndDropReorderList extends StatefulWidget {
  final List<LoyaltyCard> cards;
  final double cardHeight;
  final double headerHeight;
  final Function(int, int) onReorder;
  final Function(LoyaltyCard) onTap;
  final bool isSelectionMode;
  final Set<int> selectedIds;
  final Function(int) onToggleSelection;

  const DragAndDropReorderList({
    super.key,
    required this.cards,
    required this.cardHeight,
    required this.headerHeight,
    required this.onReorder,
    required this.onTap,
    required this.isSelectionMode,
    required this.selectedIds,
    required this.onToggleSelection,
  });

  @override
  State<DragAndDropReorderList> createState() => _DragAndDropReorderListState();
}

class _DragAndDropReorderListState extends State<DragAndDropReorderList> {
  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spaceXL,
          AppTheme.spaceLG,
          AppTheme.spaceXL,
          120,
        ),
        itemCount: widget.cards.length,
        itemBuilder: (context, index) {
          final card = widget.cards[index];
          final isSelected = widget.selectedIds.contains(card.id);
          final isLast = index == widget.cards.length - 1;

          return DragTarget<int>(
            onWillAcceptWithDetails: (details) => details.data != index,
            onAcceptWithDetails: (details) {
              final oldIndex = details.data;
              widget.onReorder(oldIndex, index);
            },
            builder: (context, candidateData, rejectedData) {
              return LongPressDraggable<int>(
                data: index,
                feedback: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: MediaQuery.of(context).size.width - AppTheme.spaceXL * 2,
                    height: widget.cardHeight,
                    decoration: BoxDecoration(
                      gradient: AppTheme.cardGradient(Color(card.headerColor)),
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                      boxShadow: AppTheme.shadowFloat,
                    ),
                    padding: const EdgeInsets.all(AppTheme.spaceLG),
                    child: _buildCardContent(card, false),
                  ),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.15,
                  child: SizedBox(height: isLast ? widget.cardHeight : widget.headerHeight),
                ),
                child: GestureDetector(
                  onTap: () {
                    if (widget.isSelectionMode) {
                      widget.onToggleSelection(card.id!);
                    } else {
                      widget.onTap(card);
                    }
                  },
                  child: SizedBox(
                    height: isLast ? widget.cardHeight : widget.headerHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: widget.cardHeight,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: AppTheme.cardGradient(Color(card.headerColor)),
                              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.15),
                                width: isSelected ? 2.5 : 0.5,
                              ),
                              boxShadow: AppTheme.shadowColoredCard(Color(card.headerColor)),
                            ),
                            padding: const EdgeInsets.all(AppTheme.spaceLG),
                            child: _buildCardContent(card, !isLast),
                          ),
                        ),
                        if (isSelected)
                          Positioned(
                            top: AppTheme.spaceMD,
                            right: AppTheme.spaceMD,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildCardContent(LoyaltyCard card, bool headerOnly) {
    final textColor = getContrastColor(card.headerColor);
    final initial = card.store.isNotEmpty ? card.store[0].toUpperCase() : 'C';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                      width: 0.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spaceSM + 2),
                Text(
                  card.store,
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                if (card.starStatus)
                  Icon(Icons.star_rounded, color: Colors.amber.shade300, size: 16),
                if (card.balance != '0') ...[
                  const SizedBox(width: AppTheme.spaceSM),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceSM + 2,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      '${card.balance} ${card.balanceType ?? ''}',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),

        if (!headerOnly) ...[
          // Barcode area
          Center(
            child: RepaintBoundary(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceLG,
                  vertical: is2DBarcode(card.barcodeType)
                      ? AppTheme.spaceSM
                      : AppTheme.spaceMD,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: BarcodeWidget(
                  barcode: getBarcodeType(card.barcodeType),
                  data: card.cardId,
                  width: is2DBarcode(card.barcodeType) ? 90 : 200,
                  height: is2DBarcode(card.barcodeType) ? 90 : 52,
                  drawText: false,
                  color: Colors.black,
                  errorBuilder: (context, error) {
                    debugPrint(
                      'Barcode render failed for ${card.barcodeType}, using CODE128. Error: $error',
                    );
                    return BarcodeWidget(
                      barcode: Barcode.code128(),
                      data: card.cardId,
                      width: 200,
                      height: 52,
                      drawText: false,
                      color: Colors.black,
                      errorBuilder: (context, err) => Center(
                        child: Text(
                          card.cardId,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Footer row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  card.cardId,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: textColor.withValues(alpha: 0.7),
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (card.expiry != null)
                Text(
                  'SKT: ${formatCardDate(card.expiry!)}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: textColor.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
