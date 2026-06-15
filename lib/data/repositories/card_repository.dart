import '../../domain/models/card.dart';
import '../../domain/models/group.dart';
import '../services/database_service.dart';

class CardRepository {
  final DatabaseService _dbService;

  CardRepository({DatabaseService? dbService}) : _dbService = dbService ?? DatabaseService.instance;

  Future<List<LoyaltyCard>> getCards({
    String? groupId,
    String? searchQuery,
    bool includeArchived = false,
  }) async {
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final results = await _dbService.searchCards(searchQuery, includeArchived: includeArchived);
      if (groupId != null) {
        // Filter search results by group if group is selected
        final groupCardIds = (await _dbService.getCardsInGroup(groupId, includeArchived: includeArchived))
            .map((c) => c.id)
            .toSet();
        return results.where((card) => groupCardIds.contains(card.id)).toList();
      }
      return results;
    }

    if (groupId != null) {
      return await _dbService.getCardsInGroup(groupId, includeArchived: includeArchived);
    }

    return await _dbService.getAllCards(includeArchived: includeArchived);
  }

  Future<LoyaltyCard?> getCardById(int id) async {
    return await _dbService.getCard(id);
  }

  Future<int> saveCard(LoyaltyCard card, {List<String>? groupIds}) async {
    int cardId;
    if (card.id == null) {
      cardId = await _dbService.insertCard(card);
    } else {
      await _dbService.updateCard(card);
      cardId = card.id!;
    }

    if (groupIds != null) {
      await _dbService.setCardGroups(cardId, groupIds);
    }

    return cardId;
  }

  Future<void> deleteCard(int id) async {
    await _dbService.deleteCard(id);
  }

  Future<void> setCardArchived(int id, bool archived) async {
    final card = await _dbService.getCard(id);
    if (card != null) {
      await _dbService.updateCard(card.copyWith(archiveStatus: archived));
    }
  }

  Future<void> setCardStarred(int id, bool starred) async {
    final card = await _dbService.getCard(id);
    if (card != null) {
      await _dbService.updateCard(card.copyWith(starStatus: starred));
    }
  }

  Future<void> updateCardBalance(int id, String balance, {String? balanceType}) async {
    final card = await _dbService.getCard(id);
    if (card != null) {
      await _dbService.updateCard(card.copyWith(
        balance: balance,
        balanceType: balanceType ?? card.balanceType,
      ));
    }
  }

  Future<void> updateCardLastUsed(int id) async {
    final card = await _dbService.getCard(id);
    if (card != null) {
      await _dbService.updateCard(card.copyWith(lastUsed: DateTime.now()));
    }
  }

  // --- Group Management ---

  Future<List<LoyaltyGroup>> getGroups() async {
    return await _dbService.getAllGroups();
  }

  Future<void> saveGroup(LoyaltyGroup group) async {
    await _dbService.insertGroup(group);
  }

  Future<void> deleteGroup(String id) async {
    await _dbService.deleteGroup(id);
  }

  Future<void> reorderGroups(List<LoyaltyGroup> groups) async {
    for (int i = 0; i < groups.length; i++) {
      await _dbService.updateGroupOrder(groups[i].id, i);
    }
  }

  Future<List<String>> getCardGroups(int cardId) async {
    return await _dbService.getCardGroupIds(cardId);
  }

  Future<void> setCardGroups(int cardId, List<String> groupIds) async {
    await _dbService.setCardGroups(cardId, groupIds);
  }
}
