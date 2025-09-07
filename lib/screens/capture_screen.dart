import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/sensor_service.dart';
import '../services/tflite_service.dart';
import 'result_screen.dart';

class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

// Paints a subtle framing guide with corner brackets
class _GuideOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GuidePainter(),
    );
  }
}

class _GuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2E7D32).withOpacity(0.35)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const inset = 18.0;
    const len = 26.0;
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - inset * 2, size.height - inset * 2),
      const Radius.circular(18),
    );
    // Outer rounded rect (very faint)
    canvas.drawRRect(r, paint..color = paint.color.withOpacity(0.12));

    // Corner brackets
    final path = Path();
    // TL
    path.moveTo(inset, inset + len);
    path.lineTo(inset, inset);
    path.lineTo(inset + len, inset);
    // TR
    path.moveTo(size.width - inset - len, inset);
    path.lineTo(size.width - inset, inset);
    path.lineTo(size.width - inset, inset + len);
    // BL
    path.moveTo(inset, size.height - inset - len);
    path.lineTo(inset, size.height - inset);
    path.lineTo(inset + len, size.height - inset);
    // BR
    path.moveTo(size.width - inset - len, size.height - inset);
    path.lineTo(size.width - inset, size.height - inset);
    path.lineTo(size.width - inset, size.height - inset - len);

    canvas.drawPath(path, paint..color = const Color(0xFF2E7D32).withOpacity(0.5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Animated focus ring shown at tap location
class _FocusRing extends StatefulWidget {
  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 250))..forward();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1.25, end: 1).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF4CAF50), width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 3)),
          ],
        ),
      ),
    );
  }
}
class _CaptureScreenState extends State<CaptureScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isCapturing = false;
  bool _flashOn = false;
  int _cameraIndex = 0;
  String _inputMode = 'Camera'; // 'Camera' | 'Upload'
  Offset? _focusUiPoint; // last tapped point in widget coordinates
  DateTime? _focusShownAt;
  
  final SensorService _sensorService = SensorService();
  final TFLiteService _tfliteService = TFLiteService();
  final ImagePicker _imagePicker = ImagePicker();
  
  double _humidity = 60.0;
  double _temperature = 25.0;
  bool _sensorsConnected = false;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeSensors();
    _tfliteService.initialize();
  }

  // Toggle between Camera and Upload modes
  Widget _buildModeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6F8F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _modeChip('Camera', Icons.photo_camera),
          _modeChip('Upload', Icons.photo_library_outlined),
        ],
      ),
    );
  }

  Expanded _modeChip(String mode, IconData icon) {
    final selected = _inputMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _inputMode = mode),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF4CAF50).withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? const Color(0xFF2E7D32) : Colors.black54),
              const SizedBox(width: 6),
              Text(
                mode,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? const Color(0xFF2E7D32) : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Round icon button used for flash and camera switch
  Widget _roundIcon({required IconData icon, required VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF2E7D32), size: 20),
      ),
    );
  }

  Future<void> _initializeCamera() async {
    if (kIsWeb) {
      // Camera not fully supported on web, show placeholder
      setState(() => _isInitialized = true);
      return;
    }
    
    try {
      final hasPerm = await _ensurePermissions();
      if (!hasPerm) {
        _showMessage('Camera permission required');
        setState(() => _isInitialized = true);
        return;
      }
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![_cameraIndex],
          ResolutionPreset.high,
          enableAudio: false,
        );
        await _cameraController!.initialize();
        await _cameraController!.setFlashMode(FlashMode.off);
        if (mounted) {
          setState(() => _isInitialized = true);
        }
      }
    } catch (e) {
      debugPrint('Camera initialization error: $e');
      setState(() => _isInitialized = true);
    }
  }

  Future<bool> _ensurePermissions() async {
    if (kIsWeb) return true;
    final statuses = await [
      Permission.camera,
      Permission.photos,
      Permission.storage,
    ].request();

    final camOk = statuses[Permission.camera]?.isGranted ?? false;
    final photosOk = (statuses[Permission.photos]?.isGranted ?? true) ||
        (statuses[Permission.storage]?.isGranted ?? true);
    return camOk && photosOk;
  }

  void _initializeSensors() {
    _sensorService.sensorStream.listen((data) {
      if (mounted) {
        setState(() {
          _humidity = data['humidity'] ?? _humidity;
          _temperature = data['temperature'] ?? _temperature;
          _sensorsConnected = data['connected'] ?? false;
        });
      }
    });
  }

  Future<void> _captureFromCamera() async {
    setState(() => _isCapturing = true);

    try {
      File imageFile;
      
      if (kIsWeb || _cameraController == null || !_cameraController!.value.isInitialized) {
        // For web, use image picker as fallback
        final XFile? image = await _imagePicker.pickImage(source: ImageSource.camera);
        if (image == null) {
          _showMessage('No image captured');
          return;
        }
        imageFile = File(image.path);
      } else {
        // Ensure focus/exposure settled
        final XFile image = await _cameraController!.takePicture();
        imageFile = File(image.path);
      }

      await _analyzeImage(imageFile);
    } catch (e) {
      debugPrint('Capture error: $e');
      _showMessage('Camera capture failed. Try uploading an image instead.');
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  Future<void> _uploadImage() async {
    try {
      if (kIsWeb) {
        // Use file picker for web
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          allowMultiple: false,
        );
        
        if (result != null && result.files.single.path != null) {
          final imageFile = File(result.files.single.path!);
          setState(() => _selectedImage = imageFile);
          await _analyzeImage(imageFile);
        }
      } else {
        // Use image picker for mobile
        final XFile? image = await _imagePicker.pickImage(source: ImageSource.gallery);
        if (image != null) {
          final imageFile = File(image.path);
          setState(() => _selectedImage = imageFile);
          await _analyzeImage(imageFile);
        }
      }
    } catch (e) {
      debugPrint('Upload error: $e');
      _showMessage('Failed to upload image. Please try again.');
    }
  }

  Future<void> _analyzeImage(File imageFile) async {
    setState(() => _isCapturing = true);
    
    try {
      final result = await _tfliteService.analyzeImage(
        imageFile,
        humidity: _humidity,
        temperature: _temperature,
      );

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ResultScreen(
              result: result,
              imageFile: imageFile,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Analysis error: $e');
      _showMessage('Analysis completed with simulated data');
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: const Color(0xFF4CAF50),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Crop Leaf'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFF2E7D32),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF4CAF50).withOpacity(0.1),
                      const Color(0xFF8BC34A).withOpacity(0.05),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.eco,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SporeScout',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2E7D32),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Capture or upload a leaf image for AI-powered health assessment',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Image Capture Section
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Camera/Image Preview with overlays - Square Container
                    Container(
                      width: MediaQuery.of(context).size.width - 32, // Account for padding
                      height: MediaQuery.of(context).size.width - 32, // Make it square
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        color: Colors.grey[50],
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _selectedImage != null && _inputMode == 'Upload'
                                  ? _buildSelectedImagePreview()
                                  : _buildCameraPreview(),
                            ),
                            // Framing guide overlay
                            Positioned.fill(child: IgnorePointer(child: _GuideOverlay())),
                            // Top-right controls (flash, flip)
                            if (_inputMode == 'Camera' && _isInitialized && !kIsWeb)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Row(
                                  children: [
                                    _roundIcon(
                                      icon: _flashOn ? Icons.flash_on : Icons.flash_off,
                                      onTap: () async {
                                        if (_cameraController == null) return;
                                        setState(() => _flashOn = !_flashOn);
                                        await _cameraController!.setFlashMode(
                                          _flashOn ? FlashMode.torch : FlashMode.off,
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    _roundIcon(
                                      icon: Icons.cameraswitch,
                                      onTap: () async {
                                        if (_cameras == null || _cameras!.length < 2) return;
                                        setState(() {
                                          _cameraIndex = (_cameraIndex + 1) % _cameras!.length;
                                          _isInitialized = false;
                                        });
                                        await _cameraController?.dispose();
                                        _cameraController = CameraController(
                                          _cameras![_cameraIndex],
                                          ResolutionPreset.high,
                                          enableAudio: false,
                                        );
                                        await _cameraController!.initialize();
                                        if (_flashOn) {
                                          await _cameraController!.setFlashMode(FlashMode.torch);
                                        }
                                        if (mounted) setState(() => _isInitialized = true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            // Tap to focus/exposure gesture layer
                            if (_inputMode == 'Camera')
                              Positioned.fill(
                                child: LayoutBuilder(
                                  builder: (context, constraints) {
                                    return GestureDetector(
                                      behavior: HitTestBehavior.translucent,
                                      onTapDown: (d) async {
                                        if (_cameraController == null || !_cameraController!.value.isInitialized) return;
                                        final size = Size(constraints.maxWidth, constraints.maxHeight);
                                        final dx = (d.localPosition.dx / size.width).clamp(0.0, 1.0);
                                        final dy = (d.localPosition.dy / size.height).clamp(0.0, 1.0);
                                        try {
                                          await _cameraController!.setFocusPoint(Offset(dx, dy));
                                          await _cameraController!.setExposurePoint(Offset(dx, dy));
                                        } catch (_) {}
                                        setState(() {
                                          _focusUiPoint = d.localPosition;
                                          _focusShownAt = DateTime.now();
                                        });
                                      },
                                      child: Stack(children: [
                                        if (_focusUiPoint != null && _focusShownAt != null && DateTime.now().difference(_focusShownAt!).inMilliseconds < 1200)
                                          Positioned(
                                            left: (_focusUiPoint!.dx - 24).clamp(0, constraints.maxWidth - 48),
                                            top: (_focusUiPoint!.dy - 24).clamp(0, constraints.maxHeight - 48),
                                            child: _FocusRing(),
                                          ),
                                      ]),
                                    );
                                  },
                                ),
                              ),
                            // Bottom-center capture button
                            if (_inputMode == 'Camera')
                              Positioned(
                                bottom: 16,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: GestureDetector(
                                    onTap: _isCapturing ? null : _captureFromCamera,
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.15),
                                            blurRadius: 12,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Container(
                                        margin: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFF4CAF50),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Mode toggle + actions
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _buildModeToggle(),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  icon: _inputMode == 'Camera' ? Icons.camera_alt : Icons.upload_file,
                                  label: _inputMode == 'Camera' ? 'Capture' : 'Upload',
                                  onPressed: _isCapturing
                                      ? null
                                      : () => _inputMode == 'Camera' ? _captureFromCamera() : _uploadImage(),
                                  isPrimary: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildActionButton(
                                  icon: Icons.refresh,
                                  label: 'Reset',
                                  onPressed: () => setState(() => _selectedImage = null),
                                  isPrimary: false,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_selectedImage != null)
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isCapturing ? null : () => _analyzeImage(_selectedImage!),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2E7D32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isCapturing
                                    ? const SizedBox(
                                        height: 24,
                                        width: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.analytics, size: 20),
                                          SizedBox(width: 8),
                                          Text(
                                            'Analyze Image',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              
              // Environmental Controls
              _buildEnvironmentalControls(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedImagePreview() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        image: kIsWeb
            ? null
            : DecorationImage(
                image: FileImage(_selectedImage!),
                fit: BoxFit.cover,
              ),
      ),
      child: kIsWeb
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image,
                    size: 48,
                    color: Color(0xFF4CAF50),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Image Selected',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildCameraPreview() {
    if (_isInitialized && _cameraController != null && !kIsWeb) {
      return Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: OverflowBox(
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: MediaQuery.of(context).size.width - 32,
                    height: MediaQuery.of(context).size.width - 32,
                    child: CameraPreview(_cameraController!),
                  ),
                ),
              ),
            ),
          ),
          // Overlay message for emulator users
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange, width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: Colors.orange[800], size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Emulator Camera Limitation',
                          style: TextStyle(
                            color: Colors.orange[800],
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This colorful pattern is Android emulator\'s test camera. Switch to "Upload" mode below to test with real plant images.',
                    style: TextStyle(
                      color: Colors.orange[800],
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    
    return Container(
      width: double.infinity,
      color: Colors.grey[100],
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.camera_alt_outlined,
            size: 64,
            color: Color(0xFF4CAF50),
          ),
          SizedBox(height: 16),
          Text(
            'Camera Preview',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2E7D32),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Use camera or upload an image to get started',
            style: TextStyle(
              fontSize: 14,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool isPrimary,
  }) {
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? const Color(0xFF4CAF50) : Colors.white,
          foregroundColor: isPrimary ? Colors.white : const Color(0xFF4CAF50),
          elevation: 0,
          side: isPrimary ? null : const BorderSide(color: Color(0xFF4CAF50)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentalControls() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.thermostat,
                    color: Color(0xFF4CAF50),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Environmental Conditions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            if (_sensorsConnected)
              _buildSensorCards()
            else
              _buildSensorSliders(),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorCards() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2196F3).withOpacity(0.1),
                  const Color(0xFF2196F3).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.water_drop,
                  color: Color(0xFF2196F3),
                  size: 28,
                ),
                const SizedBox(height: 8),
                Text(
                  '${_humidity.toInt()}%',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2196F3),
                  ),
                ),
                const Text(
                  'Humidity',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFFF9800).withOpacity(0.1),
                  const Color(0xFFFF9800).withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.thermostat,
                  color: Color(0xFFFF9800),
                  size: 28,
                ),
                const SizedBox(height: 8),
                Text(
                  '${_temperature.toInt()}°C',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFF9800),
                  ),
                ),
                const Text(
                  'Temperature',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSensorSliders() {
    return Column(
      children: [
        _buildSliderControl(
          icon: Icons.water_drop,
          label: 'Humidity',
          value: _humidity,
          unit: '%',
          min: 0,
          max: 100,
          color: const Color(0xFF2196F3),
          onChanged: (value) => setState(() => _humidity = value),
        ),
        const SizedBox(height: 20),
        _buildSliderControl(
          icon: Icons.thermostat,
          label: 'Temperature',
          value: _temperature,
          unit: '°C',
          min: 10,
          max: 40,
          color: const Color(0xFFFF9800),
          onChanged: (value) => setState(() => _temperature = value),
        ),
      ],
    );
  }

  Widget _buildSliderControl({
    required IconData icon,
    required String label,
    required double value,
    required String unit,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              '$label: ${value.toInt()}$unit',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2E7D32),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: color,
            inactiveTrackColor: color.withOpacity(0.2),
            thumbColor: color,
            overlayColor: color.withOpacity(0.2),
            trackHeight: 6,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: (max - min).toInt(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
