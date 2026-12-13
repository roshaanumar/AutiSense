import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter_gdx_plus/tflite_flutter_gdx_plus.dart';
import 'session_log.dart';

// Only these expressions are shown. Other labels in labels.txt are ignored.
const List<String> _shownLabels = ['happy', 'sad', 'surprise'];

class CameraTestPage extends StatefulWidget {
  const CameraTestPage({super.key});

  @override
  State<CameraTestPage> createState() => _CameraTestPageState();
}

class _CameraTestPageState extends State<CameraTestPage> {
  static const Color primary = Color(0xFF6B38D4);
  static const Color background = Color(0xFFF7F9FB);
  static const Color darkText = Color(0xFF30204F);
  static const Color secondaryText = Color(0xFF716785);

  CameraController? _controller;
  Interpreter? _interpreter;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast),
  );
  List<String> _labels = [];
  String _status = 'Starting...';
  String _emotion = '-';
  double _score = 0;
  bool _busy = false;
  bool _testing = false;
  int _processed = 0;
  int _seen = 0;
  int _secondsLeft = 60;
  Timer? _timer;
  EmotionSessionLog? _log;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    try {
      final rawLabels = await rootBundle.loadString('assets/labels.txt');
      _labels = rawLabels
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      _interpreter = await Interpreter.fromAsset('assets/emotion.tflite');
      final cameras = await availableCameras();
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      setState(() {
        _controller = controller;
        _status = 'Ready. Press Start to run the 60-second test.';
      });
    } catch (e) {
      setState(() => _status = 'Error: $e');
    }
  }

  void _start() {
    if (_controller == null || _interpreter == null) return;
    setState(() {
      _testing = true;
      _processed = 0;
      _seen = 0;
      _secondsLeft = 60;
      _emotion = '-';
      _score = 0;
      _status = 'Testing... 60 seconds left';
    });
    _log = EmotionSessionLog();
    _controller!.startImageStream(_onFrame);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _finish();
    });
  }

  Future<void> _onFrame(CameraImage image) async {
    _seen++;
    if (_busy) return;
    _busy = true;
    try {
      final rotation = _controller!.description.sensorOrientation;
      final plane = image.planes.first;
      final inputImage = InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotationValue.fromRawValue(rotation) ??
              InputImageRotation.rotation0deg,
          format: InputImageFormat.nv21,
          bytesPerRow: plane.bytesPerRow,
        ),
      );

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted) return;

      if (faces.isEmpty) {
        _log?.recordFrame('no face');
        setState(() {
          _emotion = 'No face found';
          _score = 0;
        });
        return;
      }

      final input = _faceInput(image, faces.first.boundingBox, rotation);
      final output = List.generate(1, (_) => List.filled(7, 0.0));
      _interpreter!.run(input, output);
      _processed++;

      final scores = output[0];

      // Pick the best of the shown labels only (happy, sad, surprise).
      var best = -1;
      for (final name in _shownLabels) {
        final idx = _labels.indexOf(name);
        if (idx < 0 || idx >= scores.length) continue;
        if (best < 0 || scores[idx] > scores[best]) best = idx;
      }
      if (best < 0) return;

      final label = _labels[best];
      _log?.recordFrame(label);
      setState(() {
        _emotion = label;
        _score = scores[best];
      });
    } catch (_) {
      // skip this frame
    } finally {
      _busy = false;
    }
  }

  // Cuts a square around the detected face and shrinks it to 48x48 (brightness only).
  List<List<List<List<double>>>> _faceInput(
      CameraImage image, Rect box, int rotation) {
    final plane = image.planes.first;
    final bytes = plane.bytes;
    final rowStride = plane.bytesPerRow;
    final w = image.width;
    final h = image.height;
    final swapped = rotation == 90 || rotation == 270;
    final uprightW = swapped ? h : w;
    final uprightH = swapped ? w : h;

    final side = (box.width > box.height ? box.width : box.height) * 1.2;
    final left = box.center.dx - side / 2;
    final top = box.center.dy - side / 2;

    return List.generate(
      1,
      (_) => List.generate(48, (r) {
        final uy = (top + (r + 0.5) * side / 48)
            .clamp(0.0, uprightH - 1.0)
            .toDouble();
        return List.generate(48, (c) {
          final ux = (left + (c + 0.5) * side / 48)
              .clamp(0.0, uprightW - 1.0)
              .toDouble();
          final value = _sampleUpright(
              bytes, rowStride, w, h, rotation, ux, uy);
          return [value / 255.0];
        });
      }),
    );
  }

  // Maps a point in the upright (rotated) image back to the raw sensor image.
  int _sampleUpright(Uint8List bytes, int rowStride, int w, int h,
      int rotation, double ux, double uy) {
    int x;
    int y;
    switch (rotation) {
      case 90:
        x = uy.toInt();
        y = h - 1 - ux.toInt();
        break;
      case 180:
        x = w - 1 - ux.toInt();
        y = h - 1 - uy.toInt();
        break;
      case 270:
        x = w - 1 - uy.toInt();
        y = ux.toInt();
        break;
      default:
        x = ux.toInt();
        y = uy.toInt();
    }
    x = x.clamp(0, w - 1);
    y = y.clamp(0, h - 1);
    return bytes[y * rowStride + x];
  }

  Future<void> _finish() async {
    _timer?.cancel();
    await _controller?.stopImageStream();
    final fps = _processed / 60;
    final summary = _log?.summary();
    setState(() {
      _testing = false;
      _status = 'Done. Processed $_processed frames in 60 seconds, '
          'about ${fps.toStringAsFixed(1)} frames per second. '
          'Camera delivered $_seen frames.'
          '${summary == null ? '' : '\nLabel changes logged: ${(summary['labelChanges'] as List).length}'}';
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _faceDetector.close();
    _controller?.dispose();
    _interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _controller != null && _controller!.value.isInitialized;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Emotion Mirror'),
        backgroundColor: Colors.white,
        foregroundColor: primary,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 300,
                child: ready
                    ? CameraPreview(_controller!)
                    : const ColoredBox(
                        color: Color(0xFFE9DDFF),
                        child: Center(
                          child: CircularProgressIndicator(color: primary),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detected expression',
                    style: TextStyle(color: secondaryText, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_emotion (${(_score * 100).toStringAsFixed(0)}%)',
                    style: const TextStyle(
                      color: darkText,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _status,
                    style: const TextStyle(color: secondaryText, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: (ready && !_testing) ? _start : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Start 60-second test'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}