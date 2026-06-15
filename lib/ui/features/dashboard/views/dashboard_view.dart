import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:barcode_widget/barcode_widget.dart';
import '../../../../domain/models/card.dart';
import 'package:zcard/ui/core/theme.dart';
import 'package:zcard/ui/core/card_utils.dart';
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
  String _viewType = 'stack'; // 'stack', 'grid', 'list'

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
          children: [
            // 1. Header (Search and Profile/Settings)
            _buildHeader(context, viewModel, isDark),

            // 2. Category Tabs (Horizontal Scroll)
            _buildCategoryTabs(viewModel),

            // 3. Sorting & Layout Controls
            _buildControls(viewModel),

            // 4. Card List Container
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScannerView()),
          );
        },
        icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
        label: Text('Kart Ekle', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.primaryBlue,
        elevation: 8,
      ),
    );
  }

  Widget _buildHeader(BuildContext context, CardsViewModel viewModel, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1C1C1E).withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Icon(Icons.search, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: viewModel.setSearchQuery,
                        decoration: InputDecoration(
                          hintText: 'Kart Ara...',
                          hintStyle: GoogleFonts.inter(color: isDark ? Colors.grey[500] : Colors.grey[600]),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          viewModel.setSearchQuery('');
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsView()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs(CardsViewModel viewModel) {
    final groups = [{'id': null, 'label': 'Hepsi'}, ...viewModel.groups.map((g) => {'id': g.id, 'label': g.id})];

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        itemCount: groups.length,
        itemBuilder: (context, index) {
          final group = groups[index];
          final id = group['id'];
          final label = group['label'] as String;
          final isSelected = viewModel.selectedGroupId == id;

          return GestureDetector(
            onTap: () => viewModel.selectGroup(id),
            child: Container(
              margin: const EdgeInsets.only(right: 8.0),
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryBlue
                    : Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF1C1C1E)
                        : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? Colors.transparent : Colors.grey.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).brightness == Brightness.dark
                          ? Colors.white70
                          : Colors.black87,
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
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${viewModel.selectedCardIds.length} seçildi',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryBlue,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.label_outline, color: AppTheme.primaryBlue, size: 20),
                  tooltip: 'Gruba Ekle',
                  onPressed: viewModel.groups.isEmpty
                      ? null
                      : () => _showBulkGroupAssignDialog(context, viewModel),
                ),
                IconButton(
                  icon: const Icon(Icons.archive_outlined, color: AppTheme.warningOrange, size: 20),
                  tooltip: 'Arşivle',
                  onPressed: () => _showBulkArchiveDialog(context, viewModel),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppTheme.errorRed, size: 20),
                  tooltip: 'Sil',
                  onPressed: () => _showBulkDeleteDialog(context, viewModel),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  tooltip: 'İptal',
                  onPressed: viewModel.toggleSelectionMode,
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                'Sırala: ',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey),
              ),
              DropdownButton<SortCriterion>(
                value: viewModel.sortCriterion,
                underline: const SizedBox(),
                icon: const Icon(Icons.arrow_drop_down, size: 16),
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
                ),
                onChanged: (val) {
                  if (val != null) viewModel.setSortCriterion(val);
                },
                items: const [
                  DropdownMenuItem(value: SortCriterion.alpha, child: Text('A-Z')),
                  DropdownMenuItem(value: SortCriterion.lastUsed, child: Text('Son Kullanılan')),
                  DropdownMenuItem(value: SortCriterion.expiry, child: Text('Son Kullanma')),
                ],
              ),
              IconButton(
                icon: Icon(
                  viewModel.isAscending ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 14,
                ),
                onPressed: viewModel.toggleSortDirection,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(Icons.view_agenda_outlined,
                    color: _viewType == 'stack' ? AppTheme.primaryBlue : Colors.grey, size: 20),
                onPressed: () => setState(() => _viewType = 'stack'),
              ),
              IconButton(
                icon: Icon(Icons.grid_view_outlined,
                    color: _viewType == 'grid' ? AppTheme.primaryBlue : Colors.grey, size: 20),
                onPressed: () => setState(() => _viewType = 'grid'),
              ),
              IconButton(
                icon: Icon(Icons.view_list_outlined,
                    color: _viewType == 'list' ? AppTheme.primaryBlue : Colors.grey, size: 20),
                onPressed: () => setState(() => _viewType = 'list'),
              ),
              IconButton(
                icon: const Icon(Icons.checklist_rtl_outlined, size: 20),
                onPressed: viewModel.toggleSelectionMode,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.credit_card_off_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            'Henüz Kart Eklenmedi',
            style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48.0),
            child: Text(
              'Fiziksel sadakat kartlarınızı dijitalleştirmek için sağ alttaki butona basın.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: Colors.grey[500]),
            ),
          ),
        ],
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
    final double cardHeight = 190.0;
    // Overlapping spacing: how much header remains visible when stacked
    final double headerHeight = 65.0;

    return DragAndDropReorderList(
      cards: viewModel.cards,
      cardHeight: cardHeight,
      headerHeight: headerHeight,
      onReorder: viewModel.reorderCardsInMemory,
      onTap: (card) => _openCardDetail(context, card),
      isSelectionMode: viewModel.isSelectionMode,
      selectedIds: viewModel.selectedCardIds,
      onToggleSelection: viewModel.toggleCardSelection,
    );
  }

  Widget _buildGridLayout(CardsViewModel viewModel) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.15, // Taller cards to fit barcodes perfectly
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: viewModel.cards.length,
      itemBuilder: (context, index) {
        final card = viewModel.cards[index];
        final isSelected = viewModel.selectedCardIds.contains(card.id);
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
              color: Color(card.headerColor),
              borderRadius: BorderRadius.circular(16),
              border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        card.store,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (card.starStatus)
                      const Icon(Icons.star, color: Colors.amber, size: 14),
                  ],
                ),

                // Barcode/QR Code Area
                Center(
                  child: RepaintBoundary(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: BarcodeWidget(
                        barcode: getBarcodeType(card.barcodeType),
                        data: card.cardId,
                        width: is2DBarcode(card.barcodeType) ? 42 : double.infinity,
                        height: 42,
                        drawText: false,
                        color: Colors.black,
                        errorBuilder: (context, error) {
                          return BarcodeWidget(
                            barcode: Barcode.code128(),
                            data: card.cardId,
                            width: double.infinity,
                            height: 42,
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
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        card.cardId,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: textColor.withValues(alpha: 0.8),
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (card.balance != '0') ...[
                      const SizedBox(width: 4),
                      Text(
                        '${card.balance} ${card.balanceType ?? ''}',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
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
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: viewModel.cards.length,
      itemBuilder: (context, index) {
        final card = viewModel.cards[index];
        final isSelected = viewModel.selectedCardIds.contains(card.id);
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 8),
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1C1C1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSelected ? const BorderSide(color: AppTheme.primaryBlue, width: 2) : BorderSide.none,
          ),
          child: ListTile(
            leading: Container(
              width: 12,
              height: 40,
              decoration: BoxDecoration(
                color: Color(card.headerColor),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            title: Text(
              card.store,
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              card.cardId,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (card.balance != '0')
                  Text(
                    '${card.balance} ${card.balanceType ?? ''}',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                  ),
                const SizedBox(width: 8),
                if (card.starStatus)
                  const Icon(Icons.star, color: Colors.amber, size: 20)
                else
                  const Icon(Icons.star_border, color: Colors.grey, size: 20),
              ],
            ),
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

  // Removed duplicate _getContrastColor - now using file-level helper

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
                leading: const Icon(Icons.label_outline),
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
        content: Text('${viewModel.selectedCardIds.length} adet kartı tamamen silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              viewModel.bulkDelete();
              Navigator.pop(context);
            },
            child: const Text('Sil', style: TextStyle(color: AppTheme.errorRed)),
          ),
        ],
      ),
    );
  }
}

// Custom widget to implement the Wallet overlapping reorderable list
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
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
        itemCount: widget.cards.length,
        itemBuilder: (context, index) {
          final card = widget.cards[index];
          final isSelected = widget.selectedIds.contains(card.id);

          // Apple Wallet Stack effect: each card overlaps the previous one
          // We wrap the item in a DragTarget and LongPressDraggable to support custom reordering.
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
                    width: MediaQuery.of(context).size.width - 32,
                    height: widget.cardHeight,
                    decoration: BoxDecoration(
                      color: Color(card.headerColor),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        )
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: _buildCardContent(card, false),
                  ),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.2,
                  child: Container(
                    height: index == widget.cards.length - 1
                        ? widget.cardHeight
                        : widget.headerHeight,
                  ),
                ),
                child: GestureDetector(
                  onTap: () {
                    if (widget.isSelectionMode) {
                      widget.onToggleSelection(card.id!);
                    } else {
                      widget.onTap(card);
                    }
                  },
                  child: Container(
                    height: index == widget.cards.length - 1
                        ? widget.cardHeight
                        : widget.headerHeight,
                    clipBehavior: Clip.none,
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
                              color: Color(card.headerColor),
                              borderRadius: BorderRadius.circular(16),
                              border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 16,
                                  offset: const Offset(0, -4),
                                  spreadRadius: -4,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                  spreadRadius: -6,
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: _buildCardContent(card, index != widget.cards.length - 1),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    card.store.isNotEmpty ? card.store[0].toUpperCase() : 'C',
                    style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: textColor, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  card.store,
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                if (card.starStatus)
                  const Icon(Icons.star, color: Colors.amber, size: 18),
                if (card.balance != '0') ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${card.balance} ${card.balanceType ?? ''}',
                      style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.bold, color: textColor),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        if (!headerOnly) ...[
          Center(
            child: RepaintBoundary(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    )
                  ],
                ),
                child: BarcodeWidget(
                  barcode: getBarcodeType(card.barcodeType),
                  data: card.cardId,
                  width: is2DBarcode(card.barcodeType) ? 160 : 220,
                  height: is2DBarcode(card.barcodeType) ? 160 : 60,
                  drawText: false,
                  color: Colors.black,
                  errorBuilder: (context, error) {
                    debugPrint('Barcode rendering failed for type ${card.barcodeType}, falling back to CODE 128. Error: $error');
                    return BarcodeWidget(
                      barcode: Barcode.code128(),
                      data: card.cardId,
                      width: 220,
                      height: 60,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                card.cardId,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: textColor.withValues(alpha: 0.8),
                  letterSpacing: 2,
                ),
              ),
              if (card.expiry != null)
                Text(
                  'SKT: ${formatCardDate(card.expiry!)}',
                  style: GoogleFonts.inter(fontSize: 11, color: textColor.withValues(alpha: 0.8)),
                ),
            ],
          )
        ],
      ],
    );
  }

}

