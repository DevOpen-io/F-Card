import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../domain/use_cases/importers.dart';
import '../repositories/card_repository.dart';
import 'database_service.dart';

class ImportExportService {
  final CardRepository _repository;
  final DatabaseService _dbService;

  ImportExportService({CardRepository? repository, DatabaseService? dbService})
      : _repository = repository ?? CardRepository(),
        _dbService = dbService ?? DatabaseService.instance;

  // Simple XOR Encryption/Decryption using SHA-256 of the password as key
  List<int> _crypt(List<int> data, String password) {
    final key = sha256.convert(utf8.encode(password)).bytes;
    final result = List<int>.filled(data.length, 0);
    for (int i = 0; i < data.length; i++) {
      result[i] = data[i] ^ key[i % key.length];
    }
    return result;
  }

  Future<void> exportBackup(String targetZipPath, String password) async {
    final cards = await _dbService.getAllCards(includeArchived: true);
    final groups = await _dbService.getAllGroups();

    // Fetch relations
    final List<Map<String, dynamic>> relations = [];
    for (final card in cards) {
      if (card.id != null) {
        final cardGroups = await _dbService.getCardGroupIds(card.id!);
        for (final gId in cardGroups) {
          relations.add({'cardID': card.id, 'groupID': gId});
        }
      }
    }

    final backupData = {
      'version': 1,
      'cards': cards.map((c) => c.toMap()).toList(),
      'groups': groups.map((g) => g.toMap()).toList(),
      'relations': relations,
    };

    final jsonString = json.encode(backupData);
    final jsonBytes = utf8.encode(jsonString);
    final encryptedBytes = _crypt(jsonBytes, password);

    final archive = Archive();
    
    // Add encrypted database file
    archive.addFile(ArchiveFile('database.fcard', encryptedBytes.length, encryptedBytes));

    // Gather images
    final docDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docDir.path, 'card_images'));
    if (await imagesDir.exists()) {
      final files = imagesDir.listSync();
      for (final file in files) {
        if (file is File) {
          final bytes = await file.readAsBytes();
          final name = p.basename(file.path);
          archive.addFile(ArchiveFile('images/$name', bytes.length, bytes));
        }
      }
    }

    final zipBytes = ZipEncoder().encode(archive);
    final zipFile = File(targetZipPath);
    await zipFile.create(recursive: true);
    await zipFile.writeAsBytes(zipBytes);
  }

  Future<void> importBackup(
    String? zipPath, {
    String? password,
    List<int>? zipBytes,
    void Function(String step, double progress)? onProgress,
  }) async {
    onProgress?.call('Yedek dosyası okunuyor...', 0.1);
    await Future.delayed(const Duration(milliseconds: 350));

    List<int> bytes;
    if (zipBytes != null) {
      bytes = zipBytes;
    } else if (zipPath != null) {
      final zipFile = File(zipPath);
      if (!await zipFile.exists()) {
        throw Exception('Yedek dosyası bulunamadı.');
      }
      bytes = await zipFile.readAsBytes();
    } else {
      throw Exception('Dosya içeriği veya yolu belirtilmedi.');
    }

    // Detect if file is JSON
    bool isJson = false;
    Map<String, dynamic>? jsonBackupData;
    try {
      final text = utf8.decode(bytes);
      final trimmed = text.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        isJson = true;
        final decoded = json.decode(trimmed);
        if (decoded is Map<String, dynamic>) {
          jsonBackupData = decoded;
        } else if (decoded is List) {
          jsonBackupData = {'cards': decoded};
        }
      }
    } catch (_) {}

    if (isJson && jsonBackupData != null) {
      onProgress?.call('JSON dosyası ayrıştırılıyor...', 0.5);
      await Future.delayed(const Duration(milliseconds: 350));

      if (jsonBackupData.containsKey('cards') && (jsonBackupData.containsKey('version') || jsonBackupData.containsKey('relations'))) {
        // This is F-Card JSON backup (unzipped)
        await _restoreDatabaseContent(jsonBackupData, onProgress);
      } else {
        // Try third-party importers automatically
        onProgress?.call('Uyumlu üçüncü taraf yedek biçimi aranıyor...', 0.7);
        await Future.delayed(const Duration(milliseconds: 350));
        
        BaseImporter? importer;
        if (jsonBackupData.containsKey('cards') || jsonBackupData.containsKey('stocard')) {
          importer = StocardImporter();
        } else if (jsonBackupData.containsKey('fidme')) {
          importer = FidmeImporter();
        } else if (jsonBackupData.containsKey('vouchers')) {
          importer = VoucherVaultImporter();
        }

        if (importer != null) {
          final result = await importer.importData(bytes);
          for (final card in result.cards) {
            await _repository.saveCard(card);
          }
          onProgress?.call('İçe aktarma başarıyla tamamlandı!', 1.0);
          await Future.delayed(const Duration(milliseconds: 350));
        } else {
          throw Exception('Bilinmeyen veya desteklenmeyen JSON yedek biçimi.');
        }
      }
      return;
    }

    // Otherwise, parse as ZIP
    onProgress?.call('Yedek arşivi (ZIP) açılıyor...', 0.3);
    await Future.delayed(const Duration(milliseconds: 350));

    final archive = ZipDecoder().decodeBytes(bytes);

    final dbFile = archive.findFile('database.fcard');
    if (dbFile == null) {
      throw Exception('Geçersiz yedek dosyası (veritabanı bulunamadı).');
    }

    onProgress?.call('Yedek verileri ayrıştırılıyor...', 0.5);
    await Future.delayed(const Duration(milliseconds: 350));

    final dbBytes = dbFile.content as List<int>;
    String jsonString;
    try {
      if (password != null && password.isNotEmpty) {
        final decryptedBytes = _crypt(dbBytes, password);
        jsonString = utf8.decode(decryptedBytes);
      } else {
        jsonString = utf8.decode(dbBytes);
      }
    } catch (_) {
      throw Exception('Hatalı şifre veya bozuk yedek dosyası.');
    }

    Map<String, dynamic> backupData;
    try {
      backupData = json.decode(jsonString) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Yedek verileri çözülemedi.');
    }

    // Extract images to card_images folder
    onProgress?.call('Kart görselleri geri yükleniyor...', 0.7);
    await Future.delayed(const Duration(milliseconds: 350));

    final docDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(docDir.path, 'card_images'));
    await imagesDir.create(recursive: true);

    for (final file in archive.files) {
      if (file.name.startsWith('images/') && !file.name.endsWith('/')) {
        final fileBytes = file.content as List<int>;
        final fileName = p.basename(file.name);
        final localFile = File(p.join(imagesDir.path, fileName));
        await localFile.writeAsBytes(fileBytes);
      }
    }

    // Restore Database Content
    await _restoreDatabaseContent(backupData, onProgress);
  }

  Future<void> _restoreDatabaseContent(
    Map<String, dynamic> backupData,
    void Function(String step, double progress)? onProgress,
  ) async {
    onProgress?.call('Kartlar ve gruplar veritabanına kaydediliyor...', 0.9);
    await Future.delayed(const Duration(milliseconds: 350));

    final List rawCards = backupData['cards'] as List? ?? [];
    final List rawGroups = backupData['groups'] as List? ?? [];
    final List rawRelations = backupData['relations'] as List? ?? [];

    final db = await _dbService.database;

    await db.transaction((txn) async {
      // Clear current database to prevent conflicts
      await txn.delete('LoyaltyCardDbIdsGroups');
      await txn.delete('LoyaltyCardDbIds');
      await txn.delete('LoyaltyCardDbGroups');

      // Restore Groups
      for (final rawG in rawGroups) {
        await txn.insert('LoyaltyCardDbGroups', rawG as Map<String, dynamic>);
      }

      // Restore Cards
      for (final rawC in rawCards) {
        await txn.insert('LoyaltyCardDbIds', rawC as Map<String, dynamic>);
      }

      // Restore Relations
      for (final rawR in rawRelations) {
        await txn.insert('LoyaltyCardDbIdsGroups', rawR as Map<String, dynamic>);
      }
    });

    onProgress?.call('İçe aktarma başarıyla tamamlandı!', 1.0);
    await Future.delayed(const Duration(milliseconds: 350));
  }

  Future<ImporterResult> importThirdParty(
    String? filePath,
    String type, {
    List<int>? fileBytes,
    String? fileName,
    void Function(String step, double progress)? onProgress,
  }) async {
    onProgress?.call('Dosya okunuyor...', 0.2);
    await Future.delayed(const Duration(milliseconds: 350));

    List<int> bytes;
    String name;

    if (fileBytes != null) {
      bytes = fileBytes;
      name = fileName ?? 'backup.json';
    } else if (filePath != null) {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Dosya bulunamadı.');
      }
      bytes = await file.readAsBytes();
      name = p.basename(filePath);
    } else {
      throw Exception('Dosya içeriği veya yolu belirtilmedi.');
    }

    onProgress?.call('Dosya biçimi kontrol ediliyor...', 0.4);
    await Future.delayed(const Duration(milliseconds: 350));

    BaseImporter importer;
    switch (type.toLowerCase()) {
      case 'stocard':
        importer = StocardImporter();
        break;
      case 'catima':
        importer = CatimaImporter();
        break;
      case 'fidme':
        importer = FidmeImporter();
        break;
      case 'vouchervault':
        importer = VoucherVaultImporter();
        break;
      default:
        throw Exception('Bilinmeyen içe aktarma tipi: $type');
    }

    if (!importer.canImport(name, bytes)) {
      throw Exception('Seçilen dosya bu içe aktarıcı ile uyumlu görünmüyor.');
    }

    onProgress?.call('Veriler ayrıştırılıyor...', 0.6);
    await Future.delayed(const Duration(milliseconds: 350));

    final result = await importer.importData(bytes);

    onProgress?.call('Kartlar veritabanına kaydediliyor...', 0.8);
    await Future.delayed(const Duration(milliseconds: 350));

    // Save parsed cards to database
    for (final card in result.cards) {
      await _repository.saveCard(card);
    }

    onProgress?.call('Tamamlandı!', 1.0);
    await Future.delayed(const Duration(milliseconds: 350));

    return result;
  }
}
