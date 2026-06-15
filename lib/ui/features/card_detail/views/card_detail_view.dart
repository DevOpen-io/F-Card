import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flip_card/flip_card.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../domain/models/card.dart';
import 'package:zcard/ui/core/theme.dart';
import 'package:zcard/ui/core/card_utils.dart';
import '../../dashboard/view_models/cards_view_model.dart';
import '../../card_edit/views/card_edit_view.dart';
import '../../settings/view_models/settings_view_model.dart';
import '../../../../data/repositories/card_repository.dart';

class CardDetailView extends StatefulWidget {
  final int cardId;

  const CardDetailView({super.key, required this.cardId});

  @override
  State<CardDetailView> createState() => _CardDetailViewState();
}

class _CardDetailViewState extends State<CardDetailView> {
  final GlobalKey<FlipCardState> _cardKey = GlobalKey<FlipCardState>();
  late final SettingsViewModel _settings;
  bool _isTransitionFinished = false;
  LoyaltyCard? _card;
  bool _isCardLoading = true;

  @override
  void initState() {
    super.initState();
    _settings = context.read<SettingsViewModel>();
    _loadFullCard();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          setState(() => _isTransitionFinished = true);
          _applyHardwareSettings();
          context.read<CardsViewModel>().useCard(widget.cardId);
        }
      });
    });
  }

  Future<void> _loadFullCard() async {
    try {
      final repository = CardRepository();
      final fullCard = await repository.getCardById(widget.cardId);
      if (mounted) {
        setState(() {
          _card = fullCard;
          _isCardLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading full card details: $e');
      if (mounted) setState(() => _isCardLoading = false);
    }
  }

  Future<void> _applyHardwareSettings() async {
    final isMobile = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    if (isMobile && _settings.isWakelockEnabled) {
      try {
        await WakelockPlus.enable();
      } catch (e) {
        debugPrint('Error enabling wakelock: $e');
      }
    }

    if (isMobile && _settings.isBrightnessMaximized) {
      try {
        await ScreenBrightness().setApplicationScreenBrightness(1.0);
      } catch (e) {
        debugPrint('Error setting brightness: $e');
      }
    }
  }

  Future<void> _restoreHardwareSettings() async {
    final isMobile = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    if (isMobile && _settings.isWakelockEnabled) {
      try {
        await WakelockPlus.disable();
      } catch (e) {
        debugPrint('Error disabling wakelock: $e');
      }
    }

    if (isMobile && _settings.isBrightnessMaximized) {
      try {
        await ScreenBrightness().resetApplicationScreenBrightness();
      } catch (e) {
        debugPrint('Error resetting brightness: $e');
      }
    }
  }

  @override
  void dispose() {
    _restoreHardwareSettings();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardsViewModel = context.read<CardsViewModel>();

    if (_isCardLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final card = _card;
    if (card == null) {
      return const Scaffold(body: Center(child: Text('Kart bulunamadı.')));
    }

    final textColor = getContrastColor(card.headerColor);

    return Scaffold(
      body: Stack(
        children: [
          // Scrollable content — no AppBar, starts from top
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.spaceXL,
              0,
              AppTheme.spaceXL,
              AppTheme.space3XL,
            ),
            child: SafeArea(
              bottom: true,
              child: Column(
                children: [
                  // Space for floating controls
                  const SizedBox(height: 60),

                  // 3D Flip Card
                  FlipCard(
                    key: _cardKey,
                    flipOnTouch: true,
                    direction: FlipDirection.HORIZONTAL,
                    front: _buildFrontCard(card, textColor, cardsViewModel),
                    back: _buildBackCard(card, textColor, cardsViewModel),
                  ),

                  const SizedBox(height: AppTheme.space3XL),

                  // Physical card photos
                  if (_isTransitionFinished)
                    _buildPhotosSection(card)
                  else
                    const SizedBox(height: 180),

                  const SizedBox(height: AppTheme.space3XL),
                ],
              ),
            ),
          ),

          // Floating transparent nav controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceMD,
                vertical: AppTheme.spaceSM,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _glassButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  Row(
                    children: [
                      _glassButton(
                        icon: card.starStatus
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        iconColor: card.starStatus ? Colors.amber.shade300 : null,
                        onTap: () async {
                          await cardsViewModel.toggleCardStar(card.id!);
                          _loadFullCard();
                        },
                      ),
                      const SizedBox(width: AppTheme.spaceSM),
                      _glassButton(
                        icon: Icons.flip_to_back_rounded,
                        onTap: () => _cardKey.currentState?.toggleCard(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 0.5,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: iconColor ?? Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFrontCard(
    LoyaltyCard card,
    Color textColor,
    CardsViewModel cardsViewModel,
  ) {
    final baseColor = Color(card.headerColor);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient(baseColor),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 0.5,
        ),
        boxShadow: AppTheme.shadowColoredCard(baseColor),
      ),
      padding: const EdgeInsets.all(AppTheme.space2XL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 0.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      card.store.isNotEmpty ? card.store[0].toUpperCase() : 'C',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w800,
                        color: textColor,
                        fontSize: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMD),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.store,
                        style: GoogleFonts.outfit(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                          letterSpacing: -0.3,
                        ),
                      ),
                      if (card.expiry != null)
                        Text(
                          'SKT: ${formatCardDate(card.expiry!)}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: textColor.withValues(alpha: 0.65),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (card.balance != '0')
                GestureDetector(
                  onTap: () => _showBalanceUpdateDialog(context, card),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceMD,
                      vertical: AppTheme.spaceXS + 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 0.5,
                      ),
                    ),
                    child: Text(
                      '${card.balance}\n${card.balanceType ?? ''}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppTheme.space2XL),

          // Barcode panel
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.space2XL,
                vertical: AppTheme.spaceXL,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.radiusLG),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 24,
                    offset: const Offset(0, 6),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _isTransitionFinished
                      ? RepaintBoundary(
                          child: BarcodeWidget(
                            barcode: getBarcodeType(card.barcodeType),
                            data: card.cardId,
                            width: is2DBarcode(card.barcodeType) ? 190 : 260,
                            height: is2DBarcode(card.barcodeType) ? 190 : 96,
                            drawText: false,
                            color: Colors.black,
                            errorBuilder: (context, error) {
                              debugPrint(
                                'Barcode render failed for ${card.barcodeType}, using CODE128. Error: $error',
                              );
                              return BarcodeWidget(
                                barcode: Barcode.code128(),
                                data: card.cardId,
                                width: 260,
                                height: 96,
                                drawText: false,
                                color: Colors.black,
                                errorBuilder: (context, err) => Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                                    child: Text(
                                      card.cardId,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      : SizedBox(
                          width: 260,
                          height: 96,
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(card.headerColor),
                              ),
                            ),
                          ),
                        ),
                  const SizedBox(height: AppTheme.spaceMD),
                  Text(
                    card.cardId,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: Colors.black54,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spaceXL),

          // Footer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'F-Card',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textColor.withValues(alpha: 0.45),
                  letterSpacing: 0.5,
                ),
              ),
              Icon(
                Icons.info_outline_rounded,
                color: textColor.withValues(alpha: 0.5),
                size: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackCard(
    LoyaltyCard card,
    Color textColor,
    CardsViewModel viewModel,
  ) {
    final baseColor = Color(card.headerColor);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient(baseColor),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 0.5,
        ),
        boxShadow: AppTheme.shadowColoredCard(baseColor),
      ),
      padding: const EdgeInsets.all(AppTheme.space2XL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Title row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kart Detayları',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  letterSpacing: -0.2,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: card.cardId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Kart numarası kopyalandı.',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceMD,
                    vertical: AppTheme.spaceXS + 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, color: textColor, size: 14),
                      const SizedBox(width: AppTheme.spaceXS),
                      Text(
                        'Kopyala',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spaceXL),

          // Info rows
          Container(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppTheme.radiusMD),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 0.5,
              ),
            ),
            child: Column(
              children: [
                _backInfoRow('Barkod Tipi', card.barcodeType ?? 'QR_CODE', textColor),
                if (card.validFrom != null) ...[
                  _infoDivider(textColor),
                  _backInfoRow('Başlangıç', formatCardDate(card.validFrom!), textColor),
                ],
                if (card.expiry != null) ...[
                  _infoDivider(textColor),
                  _backInfoRow('Son Kullanma', formatCardDate(card.expiry!), textColor),
                ],
              ],
            ),
          ),

          if (card.note.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spaceMD),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.spaceMD),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 0.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Not',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: textColor.withValues(alpha: 0.55),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceXS),
                  Text(
                    card.note,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: textColor,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppTheme.spaceXL),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: _cardActionButton(
                  icon: Icons.edit_outlined,
                  label: 'Düzenle',
                  textColor: textColor,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CardEditView(card: card),
                      ),
                    );
                    _loadFullCard();
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              Expanded(
                child: _cardActionButton(
                  icon: card.archiveStatus
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  label: card.archiveStatus ? 'Geri Al' : 'Arşivle',
                  textColor: textColor,
                  onTap: () {
                    viewModel.archiveCard(card.id!, !card.archiveStatus);
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              GestureDetector(
                onTap: () => _confirmDelete(context, viewModel, card.id!),
                child: Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMD),
                    border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3),
                      width: 0.5,
                    ),
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: textColor.withValues(alpha: 0.8),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardActionButton({
    required IconData icon,
    required String label,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 16),
            const SizedBox(width: AppTheme.spaceXS),
            Text(
              label,
              style: GoogleFonts.inter(
                color: textColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backInfoRow(String label, String value, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceXS),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: textColor.withValues(alpha: 0.6),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoDivider(Color textColor) {
    return Divider(
      height: 1,
      thickness: 0.5,
      color: textColor.withValues(alpha: 0.15),
    );
  }

  Widget _buildPhotosSection(LoyaltyCard card) {
    final images = [
      if (card.frontImagePath != null && card.frontImagePath!.isNotEmpty)
        {'title': 'Kart Ön Yüzü', 'path': card.frontImagePath!},
      if (card.backImagePath != null && card.backImagePath!.isNotEmpty)
        {'title': 'Kart Arka Yüzü', 'path': card.backImagePath!},
    ];

    if (images.isEmpty) return const SizedBox();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kart Görselleri',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppTheme.spaceMD),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            itemBuilder: (itemContext, index) {
              final img = images[index];
              return Container(
                width: 280,
                margin: const EdgeInsets.only(right: AppTheme.spaceLG),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLG),
                  color: isDark ? AppTheme.surfaceDark : Colors.white,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.07)
                        : Colors.black.withValues(alpha: 0.06),
                    width: 0.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLG),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildCardImage(img['path']!),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.black54, Colors.transparent],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                          ),
                          padding: const EdgeInsets.all(AppTheme.spaceSM),
                          child: Text(
                            img['title']!,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showBalanceUpdateDialog(BuildContext context, LoyaltyCard card) {
    final controller = TextEditingController(text: card.balance);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Bakiye Güncelle',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            hintText: 'Bakiye veya puan girin',
            hintStyle: GoogleFonts.inter(color: AppTheme.textSecondary),
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () async {
              await context
                  .read<CardsViewModel>()
                  .updateCardBalance(card.id!, controller.text);
              if (context.mounted) Navigator.pop(context);
              _loadFullCard();
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, CardsViewModel viewModel, int cardId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Kartı Sil',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
        ),
        content: const Text('Bu kart tamamen silinecektir. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              viewModel.deleteCard(cardId);
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text(
              'Sil',
              style: TextStyle(color: AppTheme.errorRed),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardImage(String path) {
    if (path.startsWith('data:image/') && path.contains(';base64,')) {
      return SafeBase64Image(base64String: path, fit: BoxFit.cover);
    } else if (kIsWeb && path.startsWith('blob:')) {
      return Image.network(path, fit: BoxFit.cover);
    } else {
      return Image.file(File(path), fit: BoxFit.cover);
    }
  }
}

class SafeBase64Image extends StatefulWidget {
  final String base64String;
  final BoxFit fit;

  const SafeBase64Image({
    super.key,
    required this.base64String,
    this.fit = BoxFit.cover,
  });

  @override
  State<SafeBase64Image> createState() => _SafeBase64ImageState();
}

class _SafeBase64ImageState extends State<SafeBase64Image> {
  Uint8List? _bytes;
  String? _cachedString;

  @override
  void initState() {
    super.initState();
    _decodeBytes();
  }

  @override
  void didUpdateWidget(SafeBase64Image oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.base64String != widget.base64String) _decodeBytes();
  }

  void _decodeBytes() {
    if (_cachedString == widget.base64String && _bytes != null) return;
    try {
      final cleanBase64 = widget.base64String.split(';base64,').last;
      setState(() {
        _bytes = base64Decode(cleanBase64);
        _cachedString = widget.base64String;
      });
    } catch (e) {
      debugPrint('Error decoding base64 image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bytes == null) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return Image.memory(_bytes!, fit: widget.fit);
  }
}
