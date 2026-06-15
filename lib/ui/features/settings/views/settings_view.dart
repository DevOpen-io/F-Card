import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:zcard/ui/core/theme.dart';
import '../view_models/settings_view_model.dart';
import '../../dashboard/view_models/cards_view_model.dart';
import 'package:zcard/data/services/import_export_service.dart';
import '../widgets/import_progress_sheet.dart';
import 'archived_cards_view.dart';


class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final ImportExportService _importExportService = ImportExportService();

  Future<void> _exportBackup(BuildContext context) async {
    final passwordController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yedeği Şifrele ve Dışa Aktar'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Güvenliğiniz için yedek dosyanızı bir şifreyle korumanız gerekir. Bu şifreyi geri yüklerken kullanacaksınız.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Yedek Şifresi',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          TextButton(
            onPressed: () {
              if (passwordController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Lütfen bir şifre girin.')),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Aktar'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final tempDir = await getTemporaryDirectory();
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final backupPath = p.join(tempDir.path, 'zcard_backup_$timestamp.zcard');

      await _importExportService.exportBackup(backupPath, passwordController.text.trim());

      // Share the file
      await Share.shareXFiles(
        [XFile(backupPath)],
        text: 'F-Card Güvenli Sadakat Kartları Yedeği',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dışa aktarım hatası: $e')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    // Pick the file
    final result = await FilePicker.pickFiles(
      type: FileType.any, // Android may block custom extensions unless any is selected
      withData: true,
    );

    if (result == null || result.files.isEmpty || !mounted) return;

    final selectedFile = result.files.first;
    if (selectedFile.path == null && selectedFile.bytes == null) return;

    final isJson = selectedFile.name.toLowerCase().endsWith('.json');
    String password = '';

    if (!isJson) {
      final passwordController = TextEditingController();
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Yedeği Geri Yükle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yedek dosyasını açmak için belirlediğiniz şifreyi girin.\nDosya: ${selectedFile.name}',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Yedek Şifresi',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
            TextButton(
              onPressed: () {
                if (passwordController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lütfen şifreyi girin.')),
                  );
                  return;
                }
                Navigator.pop(context, true);
              },
              child: const Text('Geri Yükle'),
            ),
          ],
        ),
      );

      if (confirm != true || !mounted) return;
      password = passwordController.text.trim();
    }

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ImportProgressSheet(
        title: isJson ? 'JSON Yedeği Yükleniyor' : 'F-Card Yedeği Geri Yükleniyor',
        importTask: (onProgress) async {
          await _importExportService.importBackup(
            selectedFile.path,
            password: password.isNotEmpty ? password : null,
            zipBytes: selectedFile.bytes,
            onProgress: onProgress,
          );
          if (mounted) {
            context.read<CardsViewModel>().loadCards();
            context.read<CardsViewModel>().loadGroups();
          }
          return 'Yedek başarıyla geri yüklendi ve kartlar listelendi!';
        },
      ),
    );
  }

  Future<void> _importThirdParty(BuildContext context, String type) async {
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.isEmpty || !mounted) return;

    final selectedFile = result.files.first;
    if (selectedFile.path == null && selectedFile.bytes == null) return;

    final String typeTitle = type.substring(0, 1).toUpperCase() + type.substring(1);

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ImportProgressSheet(
        title: '$typeTitle Yedeği Yükleniyor',
        importTask: (onProgress) async {
          final importResult = await _importExportService.importThirdParty(
            selectedFile.path,
            type,
            fileBytes: selectedFile.bytes,
            fileName: selectedFile.name,
            onProgress: onProgress,
          );
          if (mounted) {
            context.read<CardsViewModel>().loadCards();
          }
          return importResult.message;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Section 1: Appearance
          _buildSectionHeader('Görünüm ve Tema'),
          _buildSettingTile(
            title: 'Koyu Tema',
            subtitle: 'Uygulama renk şemasını değiştirin',
            trailing: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('Sistem', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Açık', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Koyu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (newSelection) {
                if (newSelection.isNotEmpty) {
                  settings.setThemeMode(newSelection.first);
                }
              },
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('OLED Siyah Teması', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('OLED ekranlarda tamamen siyah arka plan kullanır', style: TextStyle(fontSize: 12)),
            value: settings.isOledTheme,
            activeThumbColor: AppTheme.primaryBlue,
            onChanged: (settings.themeMode == ThemeMode.light)
                ? null
                : (val) => settings.setOledTheme(val),
          ),

          const SizedBox(height: 16),

          // Section 2: Card View Behavior
          _buildSectionHeader('Kart Ekranı Davranışları'),
          SwitchListTile(
            title: const Text('Maksimum Parlaklık', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Barkod gösterilirken ekran parlaklığını maksimize eder', style: TextStyle(fontSize: 12)),
            value: settings.isBrightnessMaximized,
            activeThumbColor: AppTheme.primaryBlue,
            onChanged: settings.setBrightnessMaximized,
          ),
          SwitchListTile(
            title: const Text('Ekranı Açık Tut', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Kart açıkken ekranın kararmasını engeller', style: TextStyle(fontSize: 12)),
            value: settings.isWakelockEnabled,
            activeThumbColor: AppTheme.primaryBlue,
            onChanged: settings.setWakelockEnabled,
          ),

          const SizedBox(height: 16),

          // Section 3: Backup & Restore
          _buildSectionHeader('Kart Yönetimi ve Yedekleme'),
          ListTile(
            leading: const Icon(Icons.archive_outlined, color: AppTheme.primaryBlue),
            title: const Text('Arşivlenmiş Kartlar', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Arşive kaldırdığınız kartları yönetin', style: TextStyle(fontSize: 12)),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ArchivedCardsView()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload_outlined, color: AppTheme.primaryBlue),
            title: const Text('Verileri Dışa Aktar', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Şifreli ZIP yedek dosyası oluşturur ve paylaşır', style: TextStyle(fontSize: 12)),
            onTap: () => _exportBackup(context),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_download_outlined, color: AppTheme.successGreen),
            title: const Text('Verileri İçe Aktar', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('F-Card yedeğini geri yükler', style: TextStyle(fontSize: 12)),
            onTap: () => _importBackup(context),
          ),

          const SizedBox(height: 16),

          // Section 4: Competitors Migration
          _buildSectionHeader('Diğer Uygulamalardan Geçiş'),
          ListTile(
            leading: const Icon(Icons.swap_horiz, color: AppTheme.warningOrange),
            title: const Text('Stocard Yedeği Yükle', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Stocard JSON yedek dosyasını içe aktarır', style: TextStyle(fontSize: 12)),
            onTap: () => _importThirdParty(context, 'stocard'),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz, color: AppTheme.warningOrange),
            title: const Text('Catima Yedeği Yükle', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Catima ZIP veya CSV yedeğini içe aktarır', style: TextStyle(fontSize: 12)),
            onTap: () => _importThirdParty(context, 'catima'),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz, color: AppTheme.warningOrange),
            title: const Text('Fidme Yedeği Yükle', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('Fidme JSON yedek dosyasını içe aktarır', style: TextStyle(fontSize: 12)),
            onTap: () => _importThirdParty(context, 'fidme'),
          ),
          ListTile(
            leading: const Icon(Icons.swap_horiz, color: AppTheme.warningOrange),
            title: const Text('VoucherVault Yedeği Yükle', style: TextStyle(fontWeight: FontWeight.w500)),
            subtitle: const Text('VoucherVault JSON yedeğini içe aktarır', style: TextStyle(fontSize: 12)),
            onTap: () => _importThirdParty(context, 'vouchervault'),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryBlue,
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return ListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: trailing,
    );
  }
}
