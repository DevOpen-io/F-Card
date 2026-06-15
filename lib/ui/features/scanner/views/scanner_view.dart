import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zcard/ui/core/theme.dart';
import '../../card_edit/views/card_edit_view.dart';

class ScannerView extends StatefulWidget {
  const ScannerView({super.key});

  @override
  State<ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends State<ScannerView> with SingleTickerProviderStateMixin {
  MobileScannerController? _scannerController;
  late AnimationController _laserController;
  late Animation<double> _laserAnimation;
  bool _isPermissionGranted = false;
  bool _isScanning = true;
  bool _isCameraSupported = true;

  @override
  void initState() {
    super.initState();
    
    // Check if camera scanning is supported on this platform
    _isCameraSupported = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    if (_isCameraSupported) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
      _checkPermission();
    } else {
      _isPermissionGranted = true; // No permission check needed for non-camera fallback
    }

    // Setup Laser line animation
    _laserController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _laserAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_laserController);
  }

  Future<void> _checkPermission() async {
    final isMobileOrWeb = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    if (isMobileOrWeb) {
      final status = await Permission.camera.request();
      setState(() {
        _isPermissionGranted = status.isGranted;
      });
    } else {
      // Desktop platforms handle permissions differently or natively
      setState(() {
        _isPermissionGranted = true;
      });
    }
  }

  @override
  void dispose() {
    _laserController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _scanFromGallery() async {
    setState(() {
      _isScanning = false;
    });

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      try {
        if (_scannerController != null) {
          final result = await _scannerController!.analyzeImage(image.path);
          if (result != null && result.barcodes.isNotEmpty) {
            final barcode = result.barcodes.first;
            final code = barcode.rawValue;
            final format = barcode.format.name;

            if (code != null && mounted) {
              _navigateToEditScreen(code, format);
              return;
            }
          }
        } else if (mounted) {
          // Fallback if no scanner controller (e.g. on Desktop):
          // Since mobile_scanner analysis isn't available, we warn or handle it
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Bu platformda görselden barkod analizi desteklenmemektedir.')),
          );
        }
      } catch (e) {
        debugPrint('Error analyzing gallery image: $e');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Görselde barkod bulunamadı. Lütfen tekrar deneyin.')),
        );
      }
    }

    setState(() {
      _isScanning = true;
    });
  }

  void _navigateToEditScreen(String code, String? format) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => CardEditView(
          initialCode: code,
          initialFormat: format,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isPermissionGranted) {
      return Scaffold(
        appBar: AppBar(title: const Text('Barkod Tara')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.camera_alt_outlined, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Kamera İzni Gerekli', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 48.0),
                child: Text(
                  'Kart barkodlarını tarayabilmek için kamera izni vermeniz gerekmektedir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _checkPermission,
                child: const Text('İzin İste'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Barkod Tara',
          style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_scannerController != null)
            ValueListenableBuilder(
              valueListenable: _scannerController!,
              builder: (context, state, child) {
                final isTorchOn = state.torchState == TorchState.on;
                return IconButton(
                  icon: Icon(
                    isTorchOn ? Icons.flash_on : Icons.flash_off,
                    color: isTorchOn ? Colors.amber : Colors.white70,
                  ),
                  onPressed: () => _scannerController!.toggleTorch(),
                );
              },
            ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. Scanner Camera View (Guarded)
          if (_isScanning && _scannerController != null)
            MobileScanner(
              controller: _scannerController!,
              onDetect: (capture) {
                final List<Barcode> barcodes = capture.barcodes;
                if (barcodes.isNotEmpty) {
                  final barcode = barcodes.first;
                  if (barcode.rawValue != null) {
                    _scannerController!.stop();
                    _navigateToEditScreen(barcode.rawValue!, barcode.format.name);
                  }
                }
              },
            )
          else if (!_isCameraSupported)
            _buildCameraFallbackView(context),

          // 2. Custom Frosty Overlay Mask (Only if camera is supported)
          if (_isCameraSupported) _buildScannerOverlay(context),

          // 3. Bottom Controls
          _buildBottomActionMenu(context),
        ],
      ),
    );
  }

  Widget _buildCameraFallbackView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_indoor_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              'Kamera Desteklenmiyor',
              style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Kamera ile tarama özelliği bu cihazda/platformda desteklenmemektedir.\nLütfen aşağıdaki menüyü kullanarak manuel ekleme yapın.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 13, color: Colors.grey[400]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerOverlay(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double scanAreaWidth = size.width * 0.75;
    final double scanAreaHeight = 200.0;

    return Stack(
      children: [
        // Darkened glass frame around scanning area
        ColorFiltered(
          colorFilter: ColorFilter.mode(
            Colors.black.withValues(alpha: 0.65),
            BlendMode.srcOut,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black,
                  backgroundBlendMode: BlendMode.dstOut,
                ),
              ),
              Center(
                child: Container(
                  width: scanAreaWidth,
                  height: scanAreaHeight,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Neon corners + animated laser line inside the scanning box
        Center(
          child: Container(
            width: scanAreaWidth,
            height: scanAreaHeight,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white12, width: 1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                // Corners
                ..._buildCornerMarkers(),

                // Animated Laser Line
                AnimatedBuilder(
                  animation: _laserAnimation,
                  builder: (context, child) {
                    final double topPosition = _laserAnimation.value * (scanAreaHeight - 4);
                    return Positioned(
                      top: topPosition,
                      left: 8,
                      right: 8,
                      child: Container(
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.successGreen.withValues(alpha: 0.8),
                              blurRadius: 8,
                              spreadRadius: 2,
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        // Hint text above scanning box
        Positioned(
          top: (size.height / 2) - 150,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Barkodu veya QR kodu vizöre ortalayın',
                style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildCornerMarkers() {
    final double length = 20.0;
    final double thickness = 3.0;
    final Color color = Colors.white;

    return [
      // Top Left
      Positioned(
        top: 0, left: 0,
        child: Container(width: length, height: thickness, color: color),
      ),
      Positioned(
        top: 0, left: 0,
        child: Container(width: thickness, height: length, color: color),
      ),
      // Top Right
      Positioned(
        top: 0, right: 0,
        child: Container(width: length, height: thickness, color: color),
      ),
      Positioned(
        top: 0, right: 0,
        child: Container(width: thickness, height: length, color: color),
      ),
      // Bottom Left
      Positioned(
        bottom: 0, left: 0,
        child: Container(width: length, height: thickness, color: color),
      ),
      Positioned(
        bottom: 0, left: 0,
        child: Container(width: thickness, height: length, color: color),
      ),
      // Bottom Right
      Positioned(
        bottom: 0, right: 0,
        child: Container(width: length, height: thickness, color: color),
      ),
      Positioned(
        bottom: 0, right: 0,
        child: Container(width: thickness, height: length, color: color),
      ),
    ];
  }

  Widget _buildBottomActionMenu(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: Colors.white12, width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionItem(
                  icon: Icons.photo_library_outlined,
                  label: 'Galeriden Seç',
                  onTap: _scanFromGallery,
                ),
                _buildActionItem(
                  icon: Icons.keyboard_outlined,
                  label: 'Manuel Ekle',
                  onTap: () => _navigateToEditScreen('', null),
                ),
                _buildActionItem(
                  icon: Icons.add_card_outlined,
                  label: 'Barkodsuz Ekle',
                  onTap: () => _navigateToEditScreen('', 'QR_CODE'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: GoogleFonts.inter(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
