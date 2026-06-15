import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:flip_card/flip_card.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../../domain/models/card.dart';
import 'package:zcard/ui/core/theme.dart';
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
    
    // We defer heavy operations (platform calls, database writes, and heavy widget rendering)
    // until after the slide transition completes to guarantee 100% butter-smooth transitions.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          setState(() {
            _isTransitionFinished = true;
          });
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
      if (mounted) {
        setState(() => _isCardLoading = false);
      }
    }
  }

  Future<void> _applyHardwareSettings() async {
    final isMobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
    
    if (isMobile && _settings.isWakelockEnabled) {
      try {
        await WakelockPlus.enable();
      } catch (e) {
        debugPrint('Error enabling wakelock: $e');
      }
    }

    if (isMobile && _settings.isBrightnessMaximized) {
      try {
        await ScreenBrightness().setScreenBrightness(1.0);
      } catch (e) {
        debugPrint('Error setting brightness: $e');
      }
    }
  }

  Future<void> _restoreHardwareSettings() async {
    final isMobile = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

    if (isMobile && _settings.isWakelockEnabled) {
      try {
        await WakelockPlus.disable();
      } catch (e) {
        debugPrint('Error disabling wakelock: $e');
      }
    }

    if (isMobile && _settings.isBrightnessMaximized) {
      try {
        await ScreenBrightness().resetScreenBrightness();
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final card = _card;
    if (card == null) {
      return const Scaffold(
        body: Center(child: Text('Kart bulunamadı.')),
      );
    }

    final textColor = _getContrastColor(card.headerColor);

    return Scaffold(
      appBar: AppBar(
        title: Text(card.store),
        actions: [
          IconButton(
            icon: Icon(
              card.starStatus ? Icons.star : Icons.star_border,
              color: card.starStatus ? Colors.amber : null,
            ),
            onPressed: () async {
              await cardsViewModel.toggleCardStar(card.id!);
              _loadFullCard();
            },
          ),
          IconButton(
            icon: const Icon(Icons.flip_to_back),
            onPressed: () => _cardKey.currentState?.toggleCard(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
          child: Column(
            children: [
              // 1. 3D Flip Card
              FlipCard(
                key: _cardKey,
                flipOnTouch: true,
                direction: FlipDirection.HORIZONTAL,
                front: _buildFrontCard(card, textColor),
                back: _buildBackCard(card, textColor, cardsViewModel),
              ),

              const SizedBox(height: 32),

              // 2. Physical Card Photos Section (Carousel)
              if (_isTransitionFinished)
                _buildPhotosSection(card)
              else
                const SizedBox(height: 180),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrontCard(LoyaltyCard card, Color textColor) {
    return Container(
      width: double.infinity,
      height: 380,
      decoration: BoxDecoration(
        color: Color(card.headerColor),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      card.store.isNotEmpty ? card.store[0].toUpperCase() : 'C',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    card.store,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              if (card.balance != '0')
                GestureDetector(
                  onTap: () => _showBalanceUpdateDialog(context, card),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${card.balance} ${card.balanceType ?? ''}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // Central Barcode Card Layout
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _isTransitionFinished
                      ? RepaintBoundary(
                          child: BarcodeWidget(
                            barcode: _getBarcode(card.barcodeType),
                            data: card.cardId,
                            width: _is2DBarcode(card.barcodeType) ? 180 : 250,
                            height: _is2DBarcode(card.barcodeType) ? 180 : 90,
                            drawText: false,
                            color: Colors.black,
                            errorBuilder: (context, error) {
                              debugPrint('Barcode rendering failed for type ${card.barcodeType}, falling back to CODE 128. Error: $error');
                              return BarcodeWidget(
                                barcode: Barcode.code128(),
                                data: card.cardId,
                                width: 250,
                                height: 90,
                                drawText: false,
                                color: Colors.black,
                                errorBuilder: (context, err) => Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                                    child: Text(
                                      card.cardId,
                                      style: const TextStyle(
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
                      : const SizedBox(
                          width: 250,
                          height: 90,
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                  const SizedBox(height: 12),
                  Text(
                    card.cardId,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Footer Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'F-Card',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor.withValues(alpha: 0.6),
                ),
              ),
              Icon(Icons.info_outline, color: textColor.withValues(alpha: 0.8)),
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
    return Container(
      width: double.infinity,
      height: 380,
      decoration: BoxDecoration(
        color: Color(card.headerColor),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kart Bilgileri',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              IconButton(
                icon: Icon(Icons.copy, color: textColor, size: 20),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: card.cardId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Kart numarası panoya kopyalandı.'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
            ],
          ),

          // Scrollable Info Area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: ListView(
                physics: const ClampingScrollPhysics(),
                children: [
                  _buildBackInfoRow(
                    'Barkod Tipi',
                    card.barcodeType ?? 'QR_CODE',
                    textColor,
                  ),
                  if (card.validFrom != null)
                    _buildBackInfoRow(
                      'Başlangıç',
                      _formatDate(card.validFrom!),
                      textColor,
                    ),
                  if (card.expiry != null)
                    _buildBackInfoRow(
                      'Son Kullanma',
                      _formatDate(card.expiry!),
                      textColor,
                    ),
                  const Divider(color: Colors.white24),
                  Text(
                    'Notlar:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textColor.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    card.note.isNotEmpty ? card.note : 'Not eklenmemiş.',
                    style: TextStyle(fontSize: 14, color: textColor),
                  ),
                ],
              ),
            ),
          ),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CardEditView(card: card),
                    ),
                  );
                  _loadFullCard();
                },
                icon: Icon(Icons.edit_outlined, color: textColor, size: 18),
                label: Text('Düzenle', style: TextStyle(color: textColor)),
                style: TextButton.styleFrom(backgroundColor: Colors.white12),
              ),
              TextButton.icon(
                onPressed: () {
                  viewModel.archiveCard(card.id!, !card.archiveStatus);
                  Navigator.pop(context);
                },
                icon: Icon(
                  card.archiveStatus
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  color: textColor,
                  size: 18,
                ),
                label: Text(
                  card.archiveStatus ? 'Geri Al' : 'Arşivle',
                  style: TextStyle(color: textColor),
                ),
                style: TextButton.styleFrom(backgroundColor: Colors.white12),
              ),
              IconButton(
                onPressed: () => _confirmDelete(context, viewModel, card.id!),
                icon: const Icon(Icons.delete_outline, color: Colors.white70),
                style: IconButton.styleFrom(backgroundColor: Colors.black26),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackInfoRow(String label, String value, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: textColor.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kart Görselleri',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            itemBuilder: (itemContext, index) {
              final img = images[index];
              return Container(
                width: 280,
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(itemContext).brightness == Brightness.dark
                      ? const Color(0xFF1C1C1E)
                      : Colors.white,
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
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
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            img['title']!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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

  Barcode _getBarcode(String? type) {
    switch (type?.toUpperCase()) {
      case 'EAN_13':
        return Barcode.ean13();
      case 'EAN_8':
        return Barcode.ean8();
      case 'CODE_128':
        return Barcode.code128();
      case 'CODE_39':
        return Barcode.code39();
      case 'UPC_A':
        return Barcode.upcA();
      case 'UPC_E':
        return Barcode.upcE();
      case 'PDF_417':
        return Barcode.pdf417();
      case 'DATA_MATRIX':
        return Barcode.dataMatrix();
      case 'AZTEC':
        return Barcode.aztec();
      case 'QR_CODE':
      default:
        return Barcode.qrCode();
    }
  }

  bool _is2DBarcode(String? type) {
    if (type == null) return true;
    final upper = type.toUpperCase();
    return upper == 'QR_CODE' || upper == 'DATA_MATRIX' || upper == 'AZTEC';
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Color _getContrastColor(int argbColor) {
    final color = Color(argbColor);
    final double luminance = color.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  void _showBalanceUpdateDialog(BuildContext context, LoyaltyCard card) {
    final controller = TextEditingController(text: card.balance);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bakiye / Puan Güncelle'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(
            hintText: 'Bakiye veya Puan girin',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () async {
              await context.read<CardsViewModel>().updateCardBalance(
                card.id!,
                controller.text,
              );
              if (context.mounted) {
                Navigator.pop(context);
              }
              _loadFullCard();
            },
            child: const Text('Güncelle'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    CardsViewModel viewModel,
    int cardId,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kartı Sil'),
        content: const Text('Bu kart tamamen silinecektir. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              viewModel.deleteCard(cardId);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Exit detail screen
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
    if (oldWidget.base64String != widget.base64String) {
      _decodeBytes();
    }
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
