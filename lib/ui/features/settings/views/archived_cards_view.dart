import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../data/repositories/card_repository.dart';
import '../../../../domain/models/card.dart';
import '../../../core/theme.dart';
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
                  padding: const EdgeInsets.all(16),
                  itemCount: _archivedCards.length,
                  itemBuilder: (itemContext, index) {
                    final card = _archivedCards[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 8),
                      color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          card.cardId,
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (card.balance != '0') ...[
                              Text(
                                '${card.balance} ${card.balanceType ?? ''}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 8),
                            ],
                            IconButton(
                              icon: const Icon(Icons.unarchive_outlined, color: AppTheme.primaryBlue),
                              tooltip: 'Arşivden Çıkar',
                              onPressed: () async {
                                await _repository.setCardArchived(card.id!, false);
                                _loadArchivedCards();
                                if (!context.mounted) return;
                                context.read<CardsViewModel>().loadCards();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('${card.store} arşivden çıkarıldı.'),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        onTap: () => _openCardDetail(card),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.archive_outlined,
            size: 80,
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'Arşivlenmiş Kart Yok',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48.0),
            child: Text(
              'Arşivlediğiniz kartlar burada listelenir. İstediğiniz zaman arşivden çıkarabilirsiniz.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ),
        ],
      ),
    );
  }
}
