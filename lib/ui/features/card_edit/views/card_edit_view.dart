import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../domain/models/card.dart';
import 'package:zcard/ui/core/theme.dart';
import '../../dashboard/view_models/cards_view_model.dart';

class CardEditView extends StatefulWidget {
  final LoyaltyCard? card; // Null means we are creating a new card
  final String? initialCode; // Set if scanned a code
  final String? initialFormat; // Set if scanned a format

  const CardEditView({
    super.key,
    this.card,
    this.initialCode,
    this.initialFormat,
  });

  @override
  State<CardEditView> createState() => _CardEditViewState();
}

class _CardEditViewState extends State<CardEditView> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _storeController;
  late TextEditingController _cardIdController;
  late TextEditingController _barcodeIdController;
  late TextEditingController _noteController;
  late TextEditingController _balanceController;
  late TextEditingController _balanceTypeController;

  String _barcodeType = 'QR_CODE';
  int _headerColor = 0xFF0A84FF; // Default blue
  DateTime? _validFrom;
  DateTime? _expiry;
  String? _frontImagePath;
  String? _backImagePath;

  bool _isDirty = false;

  final List<int> _colorPresets = [
    0xFF0A84FF, // Blue
    0xFF30D158, // Green
    0xFFFF9F0A, // Orange
    0xFFFF453A, // Red
    0xFFBF5AF2, // Purple
    0xFFFF375F, // Pink
    0xFF64D2FF, // Cyan
    0xFF5E5CE6, // Indigo
    0xFF3A3A3C, // Grey
  ];

  final List<String> _barcodeTypes = [
    'QR_CODE',
    'EAN_13',
    'EAN_8',
    'CODE_128',
    'CODE_39',
    'UPC_A',
    'UPC_E',
    'PDF_417',
    'DATA_MATRIX',
    'AZTEC',
    'CODABAR',
    'ITF',
  ];

  @override
  void initState() {
    super.initState();
    final card = widget.card;

    _storeController = TextEditingController(text: card?.store ?? '');
    _cardIdController = TextEditingController(text: card?.cardId ?? widget.initialCode ?? '');
    _barcodeIdController = TextEditingController(text: card?.barcodeId ?? '');
    _noteController = TextEditingController(text: card?.note ?? '');
    _balanceController = TextEditingController(text: card?.balance ?? '0');
    _balanceTypeController = TextEditingController(text: card?.balanceType ?? 'Puan');

    if (card != null) {
      _barcodeType = card.barcodeType ?? 'QR_CODE';
      _headerColor = card.headerColor;
      _validFrom = card.validFrom;
      _expiry = card.expiry;
      _frontImagePath = card.frontImagePath;
      _backImagePath = card.backImagePath;
    } else if (widget.initialFormat != null) {
      _barcodeType = _mapScannedFormat(widget.initialFormat!);
    }

    _storeController.addListener(_markAsDirty);
    _cardIdController.addListener(_markAsDirty);
    _barcodeIdController.addListener(_markAsDirty);
    _noteController.addListener(_markAsDirty);
    _balanceController.addListener(_markAsDirty);
    _balanceTypeController.addListener(_markAsDirty);
  }

  String _mapScannedFormat(String format) {
    final norm = format.toUpperCase().replaceAll('_', '');
    if (norm.contains('QR')) return 'QR_CODE';
    if (norm.contains('EAN13')) return 'EAN_13';
    if (norm.contains('EAN8')) return 'EAN_8';
    if (norm.contains('CODE128')) return 'CODE_128';
    if (norm.contains('CODE39')) return 'CODE_39';
    if (norm.contains('UPCA')) return 'UPC_A';
    if (norm.contains('UPCE')) return 'UPC_E';
    if (norm.contains('PDF417')) return 'PDF_417';
    if (norm.contains('DATAMATRIX')) return 'DATA_MATRIX';
    if (norm.contains('AZTEC')) return 'AZTEC';
    if (norm.contains('CODABAR')) return 'CODABAR';
    if (norm.contains('ITF')) return 'ITF';
    return 'QR_CODE';
  }

  void _markAsDirty() {
    if (!_isDirty) {
      setState(() {
        _isDirty = true;
      });
    }
  }

  @override
  void dispose() {
    _storeController.dispose();
    _cardIdController.dispose();
    _barcodeIdController.dispose();
    _noteController.dispose();
    _balanceController.dispose();
    _balanceTypeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isFront) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kameradan Çek'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeriden Seç'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final imageFile = await picker.pickImage(source: source, imageQuality: 85);
    if (imageFile == null) return;

    String imagePath = imageFile.path;
    final isDesktop = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS);

    if (!isDesktop) {
      // Crop Image on non-desktop platforms
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: imageFile.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Kart Görselini Kırp',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.ratio16x9,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Kart Görselini Kırp',
            aspectRatioLockEnabled: false,
          ),
        ],
      );
      if (croppedFile == null) return;
      imagePath = croppedFile.path;
    }

    // Save image path
    String savedPath;
    if (kIsWeb) {
      final bytes = await XFile(imagePath).readAsBytes();
      final base64Str = base64Encode(bytes);
      final extension = p.extension(imagePath);
      final mimeType = extension.toLowerCase() == '.png' ? 'image/png' : 'image/jpeg';
      savedPath = 'data:$mimeType;base64,$base64Str';
    } else {
      // Save image to app documents directory locally on mobile/desktop
      final docDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(p.join(docDir.path, 'card_images'));
      await imagesDir.create(recursive: true);

      final String extension = p.extension(imagePath);
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String label = isFront ? 'front' : 'back';
      final String newFileName = 'card_${timestamp}_$label$extension';
      savedPath = p.join(imagesDir.path, newFileName);

      await File(imagePath).copy(savedPath);
    }

    setState(() {
      _isDirty = true;
      if (isFront) {
        _frontImagePath = savedPath;
      } else {
        _backImagePath = savedPath;
      }
    });

    if (isFront) {
      _extractDominantColor(savedPath);
    }
  }

  Future<void> _extractDominantColor(String imagePath) async {
    try {
      ImageProvider provider;
      if (imagePath.startsWith('data:image/') && imagePath.contains(';base64,')) {
        final cleanBase64 = imagePath.split(';base64,').last;
        provider = MemoryImage(base64Decode(cleanBase64));
      } else {
        provider = FileImage(File(imagePath));
      }
      final paletteGenerator = await PaletteGenerator.fromImageProvider(
        provider,
        maximumColorCount: 8,
      );
      final Color? color = paletteGenerator.dominantColor?.color ?? paletteGenerator.vibrantColor?.color;
      if (color != null && mounted) {
        setState(() {
          _headerColor = color.toARGB32();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Kart rengi görselden otomatik olarak çıkarıldı.'),
            backgroundColor: Color(_headerColor),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error extracting color: $e');
    }
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final initial = isFrom ? (_validFrom ?? DateTime.now()) : (_expiry ?? DateTime.now().add(const Duration(days: 365)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        _isDirty = true;
        if (isFrom) {
          _validFrom = picked;
        } else {
          _expiry = picked;
        }
      });
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;

    final result = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Değişiklikleri Kaydetmediniz',
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Yapılan değişiklikler kaybolacaktır. Çıkmak istediğinize emin misiniz?',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Düzenlemeye Devam Et'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Değişiklikleri Yoksay', style: TextStyle(color: AppTheme.errorRed)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );

    return result ?? false;
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    final card = widget.card;
    final viewModel = context.read<CardsViewModel>();

    // Check if barcode details are edited and warn
    if (card != null &&
        (card.cardId != _cardIdController.text || card.barcodeType != _barcodeType)) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Barkod Bilgileri Değişti'),
          content: const Text(
            'Kart numarası veya barkod tipi değiştirildi. Fiziksel tarayıcılarda okunmama riski oluşabilir. Devam etmek istiyor musunuz?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Kaydet')),
          ],
        ),
      );
      if (confirm != true) return;
    }

    final newCard = LoyaltyCard(
      id: card?.id,
      store: _storeController.text.trim(),
      cardId: _cardIdController.text.trim(),
      barcodeId: _barcodeIdController.text.trim().isEmpty ? null : _barcodeIdController.text.trim(),
      barcodeType: _barcodeType,
      note: _noteController.text.trim(),
      balance: _balanceController.text.trim(),
      balanceType: _balanceTypeController.text.trim().isEmpty ? null : _balanceTypeController.text.trim(),
      headerColor: _headerColor,
      validFrom: _validFrom,
      expiry: _expiry,
      frontImagePath: _frontImagePath,
      backImagePath: _backImagePath,
      starStatus: card?.starStatus ?? false,
      lastUsed: card?.lastUsed,
      zoomLevel: card?.zoomLevel ?? 100,
      archiveStatus: card?.archiveStatus ?? false,
    );

    if (card == null) {
      await viewModel.addCard(newCard);
    } else {
      await viewModel.updateCard(newCard);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kart başarıyla kaydedildi.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.card == null;

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(isNew ? 'Yeni Kart Ekle' : 'Kartı Düzenle'),
          actions: [
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveForm,
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Store Name
                TextFormField(
                  controller: _storeController,
                  decoration: const InputDecoration(
                    labelText: 'Mağaza / Marka Adı *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.store),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Mağaza adı boş bırakılamaz.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 2. Card/Barcode ID
                TextFormField(
                  controller: _cardIdController,
                  decoration: const InputDecoration(
                    labelText: 'Kart Numarası / Barkod İçeriği *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.qr_code),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Kart numarası boş bırakılamaz.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // 3. Barcode Type & Customization Row
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _barcodeType,
                        decoration: const InputDecoration(
                          labelText: 'Barkod Tipi',
                          border: OutlineInputBorder(),
                        ),
                        items: _barcodeTypes
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _isDirty = true;
                              _barcodeType = val;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. Secondary ID (Optional)
                TextFormField(
                  controller: _barcodeIdController,
                  decoration: const InputDecoration(
                    labelText: 'İkincil Kart ID / Barkod (Opsiyonel)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.qr_code_2),
                  ),
                ),
                const SizedBox(height: 16),

                // 5. Balance & Points
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _balanceController,
                        keyboardType: TextInputType.text,
                        decoration: const InputDecoration(
                          labelText: 'Bakiye / Puan',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.monetization_on_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _balanceTypeController,
                        decoration: const InputDecoration(
                          labelText: 'Bakiye Tipi (örn. Puan, TL)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 6. Header Color Selector
                Text(
                  'Kart Rengi',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _colorPresets.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _colorPresets.length) {
                        // Custom Color Picker Button
                        return GestureDetector(
                          onTap: _showCustomColorPicker,
                          child: Container(
                            width: 38,
                            height: 38,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey, width: 2),
                            ),
                            child: const Icon(Icons.colorize, size: 18),
                          ),
                        );
                      }

                      final colorVal = _colorPresets[index];
                      final isSelected = _headerColor == colorVal;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _isDirty = true;
                            _headerColor = colorVal;
                          });
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: Theme.of(context).brightness == Brightness.dark
                                        ? Colors.white
                                        : Colors.black,
                                    width: 3)
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // 7. Dates: Valid From & Expiry
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _selectDate(context, true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          _validFrom == null
                              ? 'Başlangıç Tarihi'
                              : _formatDate(_validFrom!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _selectDate(context, false),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(
                          _expiry == null
                              ? 'Son Kullanma'
                              : _formatDate(_expiry!),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 8. Capture Card Images
                Text(
                  'Kart Fotoğrafları (Opsiyonel)',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _pickImage(true),
                        child: Container(
                          height: 100,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(12),
                            color: _frontImagePath != null ? Colors.black12 : null,
                          ),
                          child: _frontImagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _buildPreviewImage(_frontImagePath!),
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined),
                                    SizedBox(height: 4),
                                    Text('Ön Yüz Fotoğrafı', style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _pickImage(false),
                        child: Container(
                          height: 100,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.5)),
                            borderRadius: BorderRadius.circular(12),
                            color: _backImagePath != null ? Colors.black12 : null,
                          ),
                          child: _backImagePath != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: _buildPreviewImage(_backImagePath!),
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined),
                                    SizedBox(height: 4),
                                    Text('Arka Yüz Fotoğrafı', style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 9. Note
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notlar / Açıklama',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCustomColorPicker() {
    // A simple dialog containing a grid of color options to simulate a color picker
    final List<int> gridColors = [
      ..._colorPresets,
      0xFFE0A96D, 0xFF9C4146, 0xFF314E52, 0xFFF2A154,
      0xFF6D8299, 0xFF9CA17B, 0xFFD2E190, 0xFF2D4263,
      0xFFC84B31, 0xFF5F939A, 0xFF7A306C, 0xFF2A9D8F
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Özel Renk Seçin'),
        content: SizedBox(
          width: 280,
          height: 220,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: gridColors.length,
            itemBuilder: (context, index) {
              final colorVal = gridColors[index];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _isDirty = true;
                    _headerColor = colorVal;
                  });
                  Navigator.pop(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Color(colorVal),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
  Widget _buildPreviewImage(String path) {
    if (path.startsWith('data:image/') && path.contains(';base64,')) {
      final cleanBase64 = path.split(';base64,').last;
      return Image.memory(base64Decode(cleanBase64), fit: BoxFit.cover);
    } else {
      return Image.file(File(path), fit: BoxFit.cover);
    }
  }
}
