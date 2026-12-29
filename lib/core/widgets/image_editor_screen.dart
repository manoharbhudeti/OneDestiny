import 'dart:convert';
import 'dart:io' as io;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';

class ImageEditorScreen extends StatefulWidget {
  final String currentImageUrl;
  final Future<void> Function(Uint8List png) onSave;

  const ImageEditorScreen({
    super.key,
    required this.currentImageUrl,
    required this.onSave,
  });

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> {
  final TransformationController _transformationController = TransformationController();
  final GlobalKey _cropKey = GlobalKey();

  double _zoomLevel = 1.0;
  int _rotationQuarterTurns = 0;
  bool _isCropping = false;
  late String _activeImageUrl;

  @override
  void initState() {
    super.initState();
    _activeImageUrl = widget.currentImageUrl;
    _transformationController.addListener(_onTransformationChanged);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformationChanged);
    _transformationController.dispose();
    super.dispose();
  }

  void _onTransformationChanged() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    if ((scale - _zoomLevel).abs() > 0.05) {
      setState(() {
        _zoomLevel = scale.clamp(1.0, 4.0);
      });
    }
  }

  void _updateZoomLevel(double newZoom) {
    final clamped = newZoom.clamp(1.0, 4.0);
    setState(() {
      _zoomLevel = clamped;
      final matrix = Matrix4.diagonal3Values(clamped, clamped, 1.0);
      _transformationController.value = matrix;
    });
  }

  void _rotate90() {
    setState(() {
      _rotationQuarterTurns = (_rotationQuarterTurns + 1) % 4;
    });
  }

  void _resetEditor() {
    setState(() {
      _zoomLevel = 1.0;
      _rotationQuarterTurns = 0;
      _transformationController.value = Matrix4.identity();
    });
  }

  bool _imageReady = false;

  Widget _trackFrame(BuildContext context, Widget child, int? frame, bool sync) {
    _imageReady = frame != null;
    return child;
  }

  Future<void> _processAndSaveCrop() async {
    if (_isCropping) return;
    if (!_imageReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wait for the photo to load or choose another image.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    setState(() => _isCropping = true);
    try {
      final boundary = _cropKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final ByteData? bytes;
      try {
        bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (!mounted) return;
      if (bytes == null) throw StateError('Could not encode photo');
      await widget.onSave(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your profile photo. Please try again.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isCropping = false);
    }
  }

  Widget _buildImageView(String imagePath, double cropBoxSize) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: cropBoxSize,
        height: cropBoxSize,
        frameBuilder: _trackFrame,
        errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(),
      );
    } else if (imagePath.startsWith('data:image/')) {
      try {
        final base64Str = imagePath.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: cropBoxSize,
          height: cropBoxSize,
          frameBuilder: _trackFrame,
          errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(),
        );
      } catch (_) {
        return _buildFallbackIcon();
      }
    } else if (kIsWeb) {
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: cropBoxSize,
        height: cropBoxSize,
        frameBuilder: _trackFrame,
        errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(),
      );
    } else {
      return Image.file(
        io.File(imagePath),
        fit: BoxFit.cover,
        width: cropBoxSize,
        height: cropBoxSize,
        frameBuilder: _trackFrame,
        errorBuilder: (context, error, stackTrace) => _buildFallbackIcon(),
      );
    }
  }

  Widget _buildFallbackIcon() {
    return Container(
      color: const Color(0xFF26201D),
      child: const Center(
        child: Icon(Icons.person_rounded, color: AppColors.accentGold, size: 64),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final cropBoxSize = (screenSize.width - 56).clamp(240.0, 340.0);
    const goldColor = Color(0xFFEBC253);

    return Scaffold(
      backgroundColor: const Color(0xFF120C0A),
      body: SafeArea(
        child: Column(
          children: [
            // Top Minimal Header Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _CircleHeaderButton(
                    icon: Icons.close_rounded,
                    iconColor: Colors.white,
                    tooltip: 'Close',
                    onTap: () => Navigator.pop(context, null),
                  ),
                  Expanded(
                    child: Text(
                      'Crop Photo',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.instrumentSans(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _CircleHeaderButton(
                    icon: Icons.refresh_rounded,
                    iconColor: goldColor,
                    tooltip: 'Reset Zoom & Position',
                    onTap: _resetEditor,
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Circular Crop Viewport with Dimmed Surround & Golden Ring
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: cropBoxSize,
                    height: cropBoxSize,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          key: _cropKey,
                          child: Container(
                            width: cropBoxSize,
                            height: cropBoxSize,
                            decoration: BoxDecoration(
                              color: const Color(0xFF231C19),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: InteractiveViewer(
                                transformationController: _transformationController,
                                minScale: 1.0,
                                maxScale: 4.0,
                                boundaryMargin: const EdgeInsets.all(120),
                                child: RotatedBox(
                                  quarterTurns: _rotationQuarterTurns,
                                  child: _buildImageView(_activeImageUrl, cropBoxSize),
                                ),
                              ),
                            ),
                          ),
                        ),
                        IgnorePointer(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: SizedBox(
                              width: cropBoxSize,
                              height: cropBoxSize,
                              child: CustomPaint(
                                painter: _CircularCropOverlayPainter(
                                  ringColor: goldColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pinch to zoom or drag to position',
                    style: GoogleFonts.instrumentSans(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Bottom Control Sheet (Zoom Slider + Rotate + Save Photo CTA)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1310),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => _updateZoomLevel(_zoomLevel - 0.25),
                        icon: const Icon(Icons.zoom_out_rounded, color: Colors.white70, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        tooltip: 'Zoom Out',
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderThemeData(
                            trackHeight: 3,
                            activeTrackColor: goldColor,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: goldColor,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                            overlayColor: goldColor.withValues(alpha: 0.2),
                          ),
                          child: Slider(
                            value: _zoomLevel,
                            min: 1.0,
                            max: 4.0,
                            onChanged: _updateZoomLevel,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _updateZoomLevel(_zoomLevel + 0.25),
                        icon: const Icon(Icons.zoom_in_rounded, color: Colors.white70, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        tooltip: 'Zoom In',
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: const Color(0xFF28201C),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _rotate90,
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.rotate_right_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isCropping ? null : _processAndSaveCrop,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBurgundy,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.primaryBurgundy.withValues(alpha: 0.6),
                        shape: const StadiumBorder(),
                        elevation: 0,
                      ),
                      child: _isCropping
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'Save Photo',
                                  style: GoogleFonts.instrumentSans(
                                    fontSize: 15,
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
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleHeaderButton({
    required this.icon,
    required this.iconColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF1E1714),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 1),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, color: iconColor, size: 19),
          ),
        ),
      ),
    );
  }
}

/// Custom Painter for Dimmed Surround, Clipped Rule-of-Thirds Grid, and Golden Circle Ring
class _CircularCropOverlayPainter extends CustomPainter {
  final Color ringColor;

  _CircularCropOverlayPainter({required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.46;
    final circleRect = Rect.fromCircle(center: center, radius: radius);

    final fullPath = Path()..addRect(Offset.zero & size);
    final circlePath = Path()..addOval(circleRect);
    final dimmedOutside = Path.combine(PathOperation.difference, fullPath, circlePath);

    canvas.drawPath(
      dimmedOutside,
      Paint()..color = Colors.black.withValues(alpha: 0.56),
    );

    canvas.save();
    canvas.clipPath(circlePath);
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    final third = circleRect.width / 3;
    canvas.drawLine(
      Offset(circleRect.left + third, circleRect.top),
      Offset(circleRect.left + third, circleRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(circleRect.left + third * 2, circleRect.top),
      Offset(circleRect.left + third * 2, circleRect.bottom),
      gridPaint,
    );
    canvas.drawLine(
      Offset(circleRect.left, circleRect.top + third),
      Offset(circleRect.right, circleRect.top + third),
      gridPaint,
    );
    canvas.drawLine(
      Offset(circleRect.left, circleRect.top + third * 2),
      Offset(circleRect.right, circleRect.top + third * 2),
      gridPaint,
    );
    canvas.restore();

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularCropOverlayPainter oldDelegate) =>
      oldDelegate.ringColor != ringColor;
}
