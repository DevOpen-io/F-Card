import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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

  Future<void> _exportBackup() async {
    final passwordController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Yedeği Şifrele ve Dışa Aktar',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Güvenliğiniz için yedek dosyanızı bir şifreyle korumanız gerekir. Bu şifreyi geri yüklerken kullanacaksınız.',
              style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: AppTheme.spaceLG),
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
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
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
      final backupPath = p.join(tempDir.path, 'fcard_backup_$timestamp.fcard');

      await _importExportService.exportBackup(backupPath, passwordController.text.trim());

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(backupPath)],
          text: 'F-Card Güvenli Sadakat Kartları Yedeği',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dışa aktarım hatası: $e')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    final result = await FilePicker.pickFiles(
      type: FileType.any,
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
          title: Text(
            'Yedeği Geri Yükle',
            style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yedek dosyasını açmak için belirlediğiniz şifreyi girin.\nDosya: ${selectedFile.name}',
                style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: AppTheme.spaceLG),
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
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('İptal'),
            ),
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
          return 'Yedek başarıyla geri yüklendi!';
        },
      ),
    );
  }

  Future<void> _importThirdParty(String type) async {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Ayarlar',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTheme.spaceXL,
          AppTheme.spaceSM,
          AppTheme.spaceXL,
          AppTheme.space3XL,
        ),
        children: [
          // Section: Appearance
          _sectionLabel('Görünüm'),
          _settingsGroup([
            _themeTile(settings),
            _divider(),
            SwitchListTile(
              title: Text(
                'OLED Siyah Teması',
                style: Theme.of(context).listTileTheme.titleTextStyle,
              ),
              subtitle: Text(
                'OLED ekranlarda tamamen siyah arka plan',
                style: Theme.of(context).listTileTheme.subtitleTextStyle,
              ),
              value: settings.isOledTheme,
              onChanged: isDark ? (val) => settings.setOledTheme(val) : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceLG,
                vertical: AppTheme.spaceXS,
              ),
            ),
          ]),

          const SizedBox(height: AppTheme.space2XL),

          // Section: Card behavior
          _sectionLabel('Kart Ekranı'),
          _settingsGroup([
            SwitchListTile(
              title: Text(
                'Maksimum Parlaklık',
                style: Theme.of(context).listTileTheme.titleTextStyle,
              ),
              subtitle: Text(
                'Barkod gösterilirken parlaklığı maksimize eder',
                style: Theme.of(context).listTileTheme.subtitleTextStyle,
              ),
              value: settings.isBrightnessMaximized,
              onChanged: settings.setBrightnessMaximized,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceLG,
                vertical: AppTheme.spaceXS,
              ),
            ),
            _divider(),
            SwitchListTile(
              title: Text(
                'Ekranı Açık Tut',
                style: Theme.of(context).listTileTheme.titleTextStyle,
              ),
              subtitle: Text(
                'Kart açıkken ekranın kararmasını engeller',
                style: Theme.of(context).listTileTheme.subtitleTextStyle,
              ),
              value: settings.isWakelockEnabled,
              onChanged: settings.setWakelockEnabled,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceLG,
                vertical: AppTheme.spaceXS,
              ),
            ),
          ]),

          const SizedBox(height: AppTheme.space2XL),

          // Section: Backup
          _sectionLabel('Yedekleme'),
          _settingsGroup([
            _actionTile(
              context,
              icon: Icons.archive_outlined,
              iconColor: AppTheme.primaryBlue,
              title: 'Arşivlenmiş Kartlar',
              subtitle: 'Arşive kaldırılan kartları görüntüle',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ArchivedCardsView()),
              ),
            ),
            _divider(),
            _actionTile(
              context,
              icon: Icons.cloud_upload_outlined,
              iconColor: AppTheme.primaryBlue,
              title: 'Verileri Dışa Aktar',
              subtitle: 'Şifreli yedek dosyası oluştur',
              onTap: _exportBackup,
            ),
            _divider(),
            _actionTile(
              context,
              icon: Icons.cloud_download_outlined,
              iconColor: AppTheme.successGreen,
              title: 'Verileri İçe Aktar',
              subtitle: 'F-Card yedeğini geri yükle',
              onTap: _importBackup,
            ),
          ]),

          const SizedBox(height: AppTheme.space2XL),

          // Section: Migration
          _sectionLabel('Diğer Uygulamalardan Geçiş'),
          _settingsGroup([
            _actionTile(
              context,
              icon: Icons.swap_horiz_rounded,
              iconColor: AppTheme.warningOrange,
              title: 'Stocard',
              subtitle: 'Stocard JSON yedeğini içe aktar',
              onTap: () => _importThirdParty('stocard'),
            ),
            _divider(),
            _actionTile(
              context,
              icon: Icons.swap_horiz_rounded,
              iconColor: AppTheme.warningOrange,
              title: 'Catima',
              subtitle: 'Catima ZIP veya CSV yedeğini içe aktar',
              onTap: () => _importThirdParty('catima'),
            ),
            _divider(),
            _actionTile(
              context,
              icon: Icons.swap_horiz_rounded,
              iconColor: AppTheme.warningOrange,
              title: 'Fidme',
              subtitle: 'Fidme JSON yedeğini içe aktar',
              onTap: () => _importThirdParty('fidme'),
            ),
            _divider(),
            _actionTile(
              context,
              icon: Icons.swap_horiz_rounded,
              iconColor: AppTheme.warningOrange,
              title: 'VoucherVault',
              subtitle: 'VoucherVault JSON yedeğini içe aktar',
              onTap: () => _importThirdParty('vouchervault'),
            ),
          ]),

          const SizedBox(height: AppTheme.space3XL),
        ],
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppTheme.spaceXS,
        bottom: AppTheme.spaceSM,
      ),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _settingsGroup(List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        border: Border.all(
          color: theme.colorScheme.outline,
          width: 0.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }

  Widget _divider() {
    return Divider(
      height: 1,
      thickness: 0.5,
      indent: AppTheme.spaceLG,
      endIndent: 0,
      color: Theme.of(context).dividerTheme.color,
    );
  }

  Widget _themeTile(SettingsViewModel settings) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLG,
        vertical: AppTheme.spaceMD,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tema',
                  style: Theme.of(context).listTileTheme.titleTextStyle,
                ),
                Text(
                  'Renk şeması',
                  style: Theme.of(context).listTileTheme.subtitleTextStyle,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.spaceSM),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('Sistem', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Açık', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Koyu', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (newSelection) {
              if (newSelection.isNotEmpty) settings.setThemeMode(newSelection.first);
            },
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppTheme.radiusSM),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(
        title,
        style: Theme.of(context).listTileTheme.titleTextStyle,
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).listTileTheme.subtitleTextStyle,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.textSecondary.withValues(alpha: 0.5),
        size: 20,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLG,
        vertical: AppTheme.spaceXS,
      ),
    );
  }
}
