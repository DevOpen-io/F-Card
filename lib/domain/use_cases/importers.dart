import 'dart:convert';
import 'package:archive/archive.dart';
import '../../domain/models/card.dart';

class ImporterResult {
  final List<LoyaltyCard> cards;
  final String message;

  ImporterResult(this.cards, this.message);
}

abstract class BaseImporter {
  bool canImport(String fileName, List<int> bytes);
  Future<ImporterResult> importData(List<int> bytes);
}

class StocardImporter implements BaseImporter {
  @override
  bool canImport(String fileName, List<int> bytes) {
    if (fileName.endsWith('.json')) {
      try {
        final content = utf8.decode(bytes);
        final data = json.decode(content);
        return data is Map && (data.containsKey('cards') || data.containsKey('stocard'));
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  @override
  Future<ImporterResult> importData(List<int> bytes) async {
    final content = utf8.decode(bytes);
    final data = json.decode(content);
    final List<LoyaltyCard> importedCards = [];

    final rawCards = data['cards'] as List? ?? data['stocard']?['cards'] as List? ?? [];
    for (final raw in rawCards) {
      final String store = raw['merchant']?['name'] ?? raw['name'] ?? 'Bilinmeyen Mağaza';
      final String cardId = raw['barcode'] ?? raw['barcodeContent'] ?? '';
      final String note = raw['note'] ?? '';
      final String? barcodeType = raw['barcodeFormat'] ?? raw['format'] ?? raw['type'];
      final String balance = raw['balance']?.toString() ?? '0';
      final int colorValue = _parseColor(raw['color']);

      if (cardId.isNotEmpty) {
        importedCards.add(LoyaltyCard(
          store: store,
          cardId: cardId,
          note: note,
          balance: balance,
          barcodeType: _mapBarcodeType(barcodeType),
          headerColor: colorValue,
        ));
      }
    }

    return ImporterResult(importedCards, '${importedCards.length} Starbucks/Stocard kartı başarıyla ayrıştırıldı.');
  }

  int _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return 0xFF0A84FF; // Default blue
    try {
      final cleanHex = hex.replaceAll('#', '');
      if (cleanHex.length == 6) {
        return int.parse('FF$cleanHex', radix: 16);
      } else if (cleanHex.length == 8) {
        return int.parse(cleanHex, radix: 16);
      }
    } catch (_) {}
    return 0xFF0A84FF;
  }

  String _mapBarcodeType(String? original) {
    if (original == null) return 'QR_CODE';
    final normalized = original.toUpperCase().replaceAll('_', '');
    if (normalized.contains('QR')) return 'QR_CODE';
    if (normalized.contains('EAN13')) return 'EAN_13';
    if (normalized.contains('EAN8')) return 'EAN_8';
    if (normalized.contains('CODE128')) return 'CODE_128';
    if (normalized.contains('CODE39')) return 'CODE_39';
    if (normalized.contains('UPCA')) return 'UPC_A';
    if (normalized.contains('UPCE')) return 'UPC_E';
    if (normalized.contains('PDF417')) return 'PDF_417';
    if (normalized.contains('DATAMATRIX')) return 'DATA_MATRIX';
    if (normalized.contains('AZTEC')) return 'AZTEC';
    if (normalized.contains('CODABAR')) return 'CODABAR';
    if (normalized.contains('ITF')) return 'ITF';
    return 'QR_CODE';
  }
}

class CatimaImporter implements BaseImporter {
  @override
  bool canImport(String fileName, List<int> bytes) {
    return fileName.endsWith('.zip') || fileName.endsWith('.csv');
  }

  @override
  Future<ImporterResult> importData(List<int> bytes) async {
    final List<LoyaltyCard> importedCards = [];

    if (bytes.isEmpty) {
      return ImporterResult([], 'Dosya boş.');
    }

    // If it's a zip (Catima exports are usually zip containing keys.csv and images)
    if (bytes[0] == 0x50 && bytes[1] == 0x4B) {
      final archive = ZipDecoder().decodeBytes(bytes);
      final csvFile = archive.findFile('keys.csv') ?? archive.findFile('cards.csv');
      if (csvFile != null) {
        final csvContent = utf8.decode(csvFile.content as List<int>);
        importedCards.addAll(_parseCsv(csvContent));
      }
    } else {
      // It's a raw CSV file
      final csvContent = utf8.decode(bytes);
      importedCards.addAll(_parseCsv(csvContent));
    }

    return ImporterResult(importedCards, '${importedCards.length} Catima kartı başarıyla ayrıştırıldı.');
  }

  List<LoyaltyCard> _parseCsv(String csvContent) {
    final List<LoyaltyCard> list = [];
    final lines = csvContent.split('\n');
    if (lines.isEmpty) return list;

    // Detect headers
    final headers = lines.first.split(',');
    int storeIdx = headers.indexWhere((h) => h.toLowerCase().contains('name') || h.toLowerCase().contains('store'));
    int cardIdIdx = headers.indexWhere((h) => h.toLowerCase().contains('id') || h.toLowerCase().contains('barcode') || h.toLowerCase().contains('value'));
    int typeIdx = headers.indexWhere((h) => h.toLowerCase().contains('type') || h.toLowerCase().contains('format'));
    int noteIdx = headers.indexWhere((h) => h.toLowerCase().contains('note') || h.toLowerCase().contains('desc'));

    // Fallbacks if header detection fails
    if (storeIdx == -1) storeIdx = 0;
    if (cardIdIdx == -1) cardIdIdx = 1;
    if (typeIdx == -1) typeIdx = 2;
    if (noteIdx == -1) noteIdx = 3;

    for (int i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      // Basic comma split (doesn't handle commas inside quotes, but fine for simple parsing)
      final parts = line.split(',');
      if (parts.length > storeIdx && parts.length > cardIdIdx) {
        final store = parts[storeIdx].replaceAll('"', '').trim();
        final cardId = parts[cardIdIdx].replaceAll('"', '').trim();
        final note = parts.length > noteIdx ? parts[noteIdx].replaceAll('"', '').trim() : '';
        final barcodeType = parts.length > typeIdx ? parts[typeIdx].replaceAll('"', '').trim() : 'QR_CODE';

        if (store.isNotEmpty && cardId.isNotEmpty) {
          list.add(LoyaltyCard(
            store: store,
            cardId: cardId,
            note: note,
            barcodeType: barcodeType.toUpperCase(),
          ));
        }
      }
    }
    return list;
  }
}

class FidmeImporter implements BaseImporter {
  @override
  bool canImport(String fileName, List<int> bytes) {
    if (fileName.endsWith('.json')) {
      try {
        final content = utf8.decode(bytes);
        final data = json.decode(content);
        return data is Map && (data.containsKey('fidme') || data.containsKey('cards'));
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  @override
  Future<ImporterResult> importData(List<int> bytes) async {
    final content = utf8.decode(bytes);
    final data = json.decode(content);
    final List<LoyaltyCard> importedCards = [];

    final rawCards = data['cards'] as List? ?? data['fidme']?['cards'] as List? ?? [];
    for (final raw in rawCards) {
      final store = raw['title'] ?? raw['merchant_name'] ?? 'Fidme Mağaza';
      final cardId = raw['code'] ?? raw['barcode'] ?? '';
      final note = raw['notes'] ?? raw['description'] ?? '';

      if (cardId.isNotEmpty) {
        importedCards.add(LoyaltyCard(
          store: store,
          cardId: cardId,
          note: note,
          barcodeType: 'QR_CODE',
        ));
      }
    }
    return ImporterResult(importedCards, '${importedCards.length} Fidme kartı başarıyla ayrıştırıldı.');
  }
}

class VoucherVaultImporter implements BaseImporter {
  @override
  bool canImport(String fileName, List<int> bytes) {
    if (fileName.endsWith('.json')) {
      try {
        final content = utf8.decode(bytes);
        final data = json.decode(content);
        return data is List || (data is Map && data.containsKey('vouchers'));
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  @override
  Future<ImporterResult> importData(List<int> bytes) async {
    final content = utf8.decode(bytes);
    final data = json.decode(content);
    final List<LoyaltyCard> importedCards = [];

    final List rawList = data is List ? data : (data['vouchers'] as List? ?? []);
    for (final raw in rawList) {
      final store = raw['name'] ?? raw['title'] ?? 'Voucher Mağaza';
      final cardId = raw['code'] ?? raw['barcode'] ?? '';
      final note = raw['description'] ?? raw['note'] ?? '';

      if (cardId.isNotEmpty) {
        importedCards.add(LoyaltyCard(
          store: store,
          cardId: cardId,
          note: note,
          barcodeType: 'QR_CODE',
        ));
      }
    }
    return ImporterResult(importedCards, '${importedCards.length} VoucherVault kartı başarıyla ayrıştırıldı.');
  }
}
