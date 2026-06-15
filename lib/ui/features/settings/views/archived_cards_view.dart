import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/card_repository.dart';
import '../../../../domain/models/card.dart';
import '../../../core/theme.dart';
import '../../../core/card_utils.dart';
import '../../card_detail/views/card_detail_view.dart';
import '../../dashboard/view_models/cards_view_model.dart';

class ArchivedCardsView extends StatefulWidget {
  const ArchivedCardsView({super.key});

  @override
  State<ArchivedCardsView> createState() => _ArchivedCardsViewState();
}

class _ArchivedCardsViewState extends State<ArchivedCardsView> {
  final CardRepository _repository = CardRepository();
  List<LoyaltyCard> _archivedCards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArchivedCards();
  }

  Future<void> _loadArchivedCards() async {
    setState(() => _isLoading = true);
    try {
      final allCards = await _repository.getCards(includeArchived: true);
      setState(() {
        _archivedCards = allCards.where((c) => c.archiveStatus).toList();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading archived cards: $e');
      setState(() => _isLoading = false);
    }
  }

  void _openCardDetail(LoyaltyCard card) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CardDetailView(cardId: card.id!),
      ),
    );
    _loadArchivedCards();
    if (mounted) {
      context.read<CardsViewModel>().loadCards();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arşivlenmiş Kartlar'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _archivedCards.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.spaceXL,
                    AppTheme.spaceSM,
                    AppTheme.spaceXL,
                    AppTheme.space3XL,
                  ),
                  itemCount: _archivedCards.length,
                  itemBuilder: (itemContext, index) {
                    final card = _archivedCards[index];
                    final baseColor = Color(card.headerColor);
                    final textOnCard = getContrastColor(card.headerColor);
                    return GestureDetector(
                      onTap: () => _openCardDetail(card),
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
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : Colors.black.withValues(alpha: 0.06),
                            width: 0.5,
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
                                  color: textOnCard,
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
                            GestureDetector(
                              onTap: () async {
                                await _repository.setCardArchived(card.id!, false);
                                _loadArchivedCards();
                                if (!context.mounted) return;
                                context.read<CardsViewModel>().loadCards();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${card.store} arşivden çıkarıldı.',
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                    duration: const Duration(seconds: 2),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                                    ),
                                  ),
                                );
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(AppTheme.radiusSM),
                                ),
                                child: const Icon(
                                  Icons.unarchive_outlined,
                                  color: AppTheme.primaryBlue,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space3XL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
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
                Icons.archive_outlined,
                size: 36,
                color: AppTheme.textSecondary.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: AppTheme.space2XL),
            Text(
              'Arşiv Boş',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'Arşivlediğiniz kartlar burada listelenir.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
