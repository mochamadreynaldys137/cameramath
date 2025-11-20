import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:go_router/go_router.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:math_expressions/math_expressions.dart' as math;
import 'dart:ui' as ui;

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  String? _recognizedText;
  String? _result;

  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );
  final GlobalKey _viewfinderKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameraWithIOSDelay();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed && _isCameraInitialized) {
      try {
        await _controller?.resumePreview();
      } catch (e) {
        debugPrint('Camera resume failed: $e');
      }
    } else if (state == AppLifecycleState.paused) {
      await _controller?.pausePreview();
    }
  }

  Future<String> _recognizeTextFromImage(File file) async {
    final inputImage = InputImage.fromFilePath(file.path);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return recognizedText.text;
  }

  String _evaluateExpression(String text) {
    try {
      final cleanedText = text
          .toLowerCase()
          .replaceAll('x', '*')
          .replaceAll(' ', '');
      final math.Parser parser = math.Parser();
      final math.Expression expression = parser.parse(cleanedText);
      final math.ContextModel cm = math.ContextModel();
      final double eval = expression.evaluate(math.EvaluationType.REAL, cm);
      return eval.toStringAsFixed(eval.truncateToDouble() == eval ? 0 : 2);
    } catch (e) {
      return 'Invalid Expression';
    }
  }

  Future<void> _initCameraWithIOSDelay() async {
    if (Platform.isIOS) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      await _controller?.dispose();
      _controller = null;
      await _initializeCamera();
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      if (mounted) {
        _showErrorAndRedirect('Failed to initialize camera: $e');
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw Exception('No available cameras found');

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) return;

      setState(() {
        _controller = controller;
        _isCameraInitialized = true;
      });
    } catch (e) {
      debugPrint('Failed to initialize camera: $e');
      if (mounted) {
        _showErrorAndRedirect('Failed to initialize camera. Please try again.');
      }
    }
  }

  Future<void> _captureAndProcessImage() async {
    if (_isProcessing ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return;
    }

    final status = await Permission.camera.status;
    if (!status.isGranted) {
      final newStatus = await Permission.camera.request();
      if (!newStatus.isGranted) {
        _showPermissionDeniedDialog();
        return;
      }
    }

    setState(() => _isProcessing = true);

    try {
      final image = await _controller!.takePicture();
      final fullImageFile = File(image.path);
      final RenderBox? renderBox =
          _viewfinderKey.currentContext?.findRenderObject() as RenderBox?;

      if (renderBox == null) {
        throw Exception('Could not find viewfinder position.');
      }
      final viewfinderSize = renderBox.size;
      final viewfinderOffset = renderBox.localToGlobal(Offset.zero);

      final fullImageBytes = await fullImageFile.readAsBytes();
      final codec = await ui.instantiateImageCodec(fullImageBytes);
      final frame = await codec.getNextFrame();
      final fullImage = frame.image;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final double scaleX = fullImage.width / MediaQuery.of(context).size.width;
      final double scaleY =
          fullImage.height / MediaQuery.of(context).size.height;

      final srcRect = Rect.fromLTWH(
        viewfinderOffset.dx * scaleX,
        viewfinderOffset.dy * scaleY,
        viewfinderSize.width * scaleX,
        viewfinderSize.height * scaleY,
      );

      final dstRect = Rect.fromLTWH(
        0,
        0,
        viewfinderSize.width,
        viewfinderSize.height,
      );

      canvas.drawImageRect(fullImage, srcRect, dstRect, Paint());

      final picture = recorder.endRecording();
      final croppedImage = await picture.toImage(
        viewfinderSize.width.toInt(),
        viewfinderSize.height.toInt(),
      );
      final croppedByteData = await croppedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (croppedByteData == null)
        throw Exception('Failed to convert cropped image to bytes.');

      final croppedFile = File(
        '${fullImageFile.parent.path}/cropped_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await croppedFile.writeAsBytes(croppedByteData.buffer.asUint8List());

      final text = await _recognizeTextFromImage(croppedFile);
      final filteredText = _filterMathExpression(text);
      final result = _evaluateExpression(filteredText);

      await fullImageFile.delete();
      await croppedFile.delete();

      setState(() {
        _recognizedText = filteredText;
        _result = result;
      });
    } catch (e) {
      debugPrint('Error taking picture: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Something wrong: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  String _filterMathExpression(String text) {
    final regex = RegExp(r'[0-9+\-*/().^]');

    final matches = regex.allMatches(text);
    final filteredString = matches.map((match) => match.group(0)).join('');

    return filteredString;
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera Permission Required'),
        content: const Text(
          'Camera permission is needed to take a picture. Please enable it in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Go to Settings'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _showErrorAndRedirect(String message) async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        context.go('/dashboard');
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () {
              context.go('/dashboard');
            },
          ),
          backgroundColor: Colors.blueGrey.shade900,
          title: const Text(
            'Math Camera Calculator',
            style: TextStyle(color: Colors.white),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              onPressed: _initCamera,
              tooltip: 'Reload Camera',
            ),
          ],
        ),
        body: _isCameraInitialized
            ? Column(
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CameraPreview(_controller!),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final screenWidth = constraints.maxWidth;
                            final screenHeight = constraints.maxHeight;

                            final boxWidth = screenWidth * 0.8;
                            final boxHeight = screenHeight * 0.4;

                            return Align(
                              alignment: Alignment.center,
                              child: Container(
                                key: _viewfinderKey,
                                width: boxWidth,
                                height: boxHeight,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2.0,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                        ),

                        if (_isProcessing)
                          Container(
                            color: Colors.black.withOpacity(0.5),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildResultSection(),
                ],
              )
            : const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
      ),
    );
  }

  Widget _buildResultSection() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: _isProcessing ? null : _captureAndProcessImage,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: Colors.blueAccent,
            ),
            icon: const Icon(Icons.camera_alt, color: Colors.white),
            label: const Text(
              'Calculate',
              style: TextStyle(fontSize: 16, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          if (_recognizedText != null && _recognizedText!.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detected Math Expression:',
                  style: TextStyle(
                    color: Colors.grey.shade300,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _recognizedText!,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Text(
                  'Result:',
                  style: TextStyle(
                    color: Colors.grey.shade300,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _result ?? 'Calculating...',
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
