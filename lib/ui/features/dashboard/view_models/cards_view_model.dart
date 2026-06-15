import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../data/repositories/card_repository.dart';
import '../../../../domain/models/card.dart';
import '../../../../domain/models/group.dart';

enum SortCriterion { alpha, lastUsed, expiry }

class CardsViewModel extends ChangeNotifier {
  final CardRepository _repository;

  List<LoyaltyCard> _cards = [];
  List<LoyaltyGroup> _groups = [];
  String? _selectedGroupId;
  String _searchQuery = '';
  SortCriterion _sortCriterion = SortCriterion.lastUsed;
  bool _isAscending = false;
  bool _isLoading = false;

  // Selection mode for bulk operations
  bool _isSelectionMode = false;
  final Set<int> _selectedCardIds = {};

  Timer? _searchDebounce;

  CardsViewModel({CardRepository? repository}) : _repository = repository ?? CardRepository();

  List<LoyaltyCard> get cards => _cards;
  List<LoyaltyGroup> get groups => _groups;
  String? get selectedGroupId => _selectedGroupId;
  String get searchQuery => _searchQuery;
  SortCriterion get sortCriterion => _sortCriterion;
  bool get isAscending => _isAscending;
  bool get isLoading => _isLoading;
  bool get isSelectionMode => _isSelectionMode;
  Set<int> get selectedCardIds => _selectedCardIds;

  Future<void> loadGroups() async {
    try {
      _groups = await _repository.getGroups();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading groups: $e');
    }
  }

  Future<void> loadCards() async {
    _isLoading = true;
    notifyListeners();

    try {
      final fetchedCards = await _repository.getCards(
        groupId: _selectedGroupId,
        searchQuery: _searchQuery,
        includeArchived: false, // Default dashboard only shows active cards
      );

      _cards = _sortCards(fetchedCards);
    } catch (e) {
      debugPrint('Error loading cards: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<LoyaltyCard> _sortCards(List<LoyaltyCard> unsortedCards) {
    final sorted = List<LoyaltyCard>.from(unsortedCards);
    sorted.sort((a, b) {
      // Favorites (starStatus) always float to the top unless we strictly override
      if (a.starStatus != b.starStatus) {
        return a.starStatus ? -1 : 1;
      }

      int comparison = 0;
      switch (_sortCriterion) {
        case SortCriterion.alpha:
          comparison = a.store.toLowerCase().compareTo(b.store.toLowerCase());
          break;
        case SortCriterion.lastUsed:
          final aTime = a.lastUsed?.millisecondsSinceEpoch ?? 0;
          final bTime = b.lastUsed?.millisecondsSinceEpoch ?? 0;
          comparison = aTime.compareTo(bTime);
          break;
        case SortCriterion.expiry:
          final aTime = a.expiry?.millisecondsSinceEpoch ?? double.maxFinite.toInt();
          final bTime = b.expiry?.millisecondsSinceEpoch ?? double.maxFinite.toInt();
          comparison = aTime.compareTo(bTime);
          break;
      }

      return _isAscending ? comparison : -comparison;
    });
    return sorted;
  }

  void selectGroup(String? groupId) {
    _selectedGroupId = groupId;
    loadCards();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), loadCards);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  void setSortCriterion(SortCriterion criterion) {
    _sortCriterion = criterion;
    _cards = _sortCards(_cards);
    notifyListeners();
  }

  void toggleSortDirection() {
    _isAscending = !_isAscending;
    _cards = _sortCards(_cards);
    notifyListeners();
  }

  // --- Card Operations ---

  Future<void> addCard(LoyaltyCard card, {List<String>? groupIds}) async {
    await _repository.saveCard(card, groupIds: groupIds);
    await loadCards();
  }

  Future<void> updateCard(LoyaltyCard card, {List<String>? groupIds}) async {
    await _repository.saveCard(card, groupIds: groupIds);
    await loadCards();
  }

  Future<void> toggleCardStar(int cardId) async {
    final card = _cards.firstWhere((c) => c.id == cardId);
    await _repository.setCardStarred(cardId, !card.starStatus);
    await loadCards();
  }

  Future<void> archiveCard(int cardId, bool archive) async {
    await _repository.setCardArchived(cardId, archive);
    await loadCards();
  }

  Future<void> deleteCard(int cardId) async {
    await _repository.deleteCard(cardId);
    await loadCards();
  }

  Future<void> useCard(int cardId) async {
    await _repository.updateCardLastUsed(cardId);
    await loadCards();
  }

  Future<void> updateCardBalance(int cardId, String balance, {String? balanceType}) async {
    await _repository.updateCardBalance(cardId, balance, balanceType: balanceType);
    await loadCards();
  }

  // --- Reordering ---

  void reorderCardsInMemory(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final card = _cards.removeAt(oldIndex);
    _cards.insert(newIndex, card);
    notifyListeners();

    // To persist this manual ordering visual stack effect:
    // We update the last_used timestamp of the dragged card so it ranks accordingly
    // in database queries, or we simply let the user rearrange in-memory.
    // Let's update its last_used timestamp to reflect stack rearrangement:
    _repository.updateCardLastUsed(card.id!);
  }

  // --- Group Operations ---

  Future<void> createGroup(String id) async {
    final newGroup = LoyaltyGroup(id: id, order: _groups.length);
    await _repository.saveGroup(newGroup);
    await loadGroups();
  }

  Future<void> removeGroup(String id) async {
    await _repository.deleteGroup(id);
    await loadGroups();
    if (_selectedGroupId == id) {
      selectGroup(null);
    } else {
      await loadCards();
    }
  }

  Future<void> reorderGroups(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    final group = _groups.removeAt(oldIndex);
    _groups.insert(newIndex, group);
    notifyListeners();

    await _repository.reorderGroups(_groups);
  }

  // --- Selection Mode ---

  void toggleSelectionMode() {
    _isSelectionMode = !_isSelectionMode;
    _selectedCardIds.clear();
    notifyListeners();
  }

  void toggleCardSelection(int cardId) {
    if (_selectedCardIds.contains(cardId)) {
      _selectedCardIds.remove(cardId);
    } else {
      _selectedCardIds.add(cardId);
    }
    if (_selectedCardIds.isEmpty) {
      _isSelectionMode = false;
    }
    notifyListeners();
  }

  Future<void> bulkDelete() async {
    await _repository.deleteCards(_selectedCardIds.toList());
    toggleSelectionMode();
    await loadCards();
  }

  Future<void> bulkArchive(bool archive) async {
    await _repository.archiveCards(_selectedCardIds.toList(), archive);
    toggleSelectionMode();
    await loadCards();
  }

  Future<void> bulkAssignGroup(String groupId) async {
    for (final id in _selectedCardIds) {
      final currentGroups = await _repository.getCardGroups(id);
      if (!currentGroups.contains(groupId)) {
        currentGroups.add(groupId);
        await _repository.setCardGroups(id, currentGroups);
      }
    }
    toggleSelectionMode();
    await loadCards();
  }
}
