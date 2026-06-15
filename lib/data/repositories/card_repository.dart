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
    await _dbService.updateCardField(id, {'archive_status': archived ? 1 : 0});
  }

  Future<void> setCardStarred(int id, bool starred) async {
    await _dbService.updateCardField(id, {'star_status': starred ? 1 : 0});
  }

  Future<void> updateCardBalance(int id, String balance, {String? balanceType}) async {
    final fields = <String, dynamic>{'balance': balance};
    if (balanceType != null) fields['balance_type'] = balanceType;
    await _dbService.updateCardField(id, fields);
  }

  Future<void> updateCardLastUsed(int id) async {
    await _dbService.updateCardField(
      id,
      {'last_used': DateTime.now().millisecondsSinceEpoch},
    );
  }

  Future<void> deleteCards(List<int> ids) async {
    await _dbService.deleteCards(ids);
  }

  Future<void> archiveCards(List<int> ids, bool archived) async {
    await _dbService.archiveCards(ids, archived);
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
    await _dbService.reorderGroups(groups);
  }

  Future<List<String>> getCardGroups(int cardId) async {
    return await _dbService.getCardGroupIds(cardId);
  }

  Future<void> setCardGroups(int cardId, List<String> groupIds) async {
    await _dbService.setCardGroups(cardId, groupIds);
  }
}
