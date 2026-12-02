import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:tflite_flutter_gdx_plus/tflite_flutter_gdx_plus.dart';

class CameraTestPage extends StatefulWidget {
  const CameraTestPage({super.key});

  @override
  State<CameraTestPage> createState() => _CameraTestPageState();
}

class _CameraTestPageState extends State<CameraTestPage> {
  CameraController? _controller;
  Interpreter? _interpreter;
  String _status = 'Starting...';
  bool _busy = false;
  bool _testing = false;
  int _processed = 0;
  int _seen = 0;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    try {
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
        imageFormatGroup: ImageFormatGroup.yuv420,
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
      _status = 'Testing... 60 seconds left';
    });
    _controller!.startImageStream(_onFrame);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) _finish();
    });
  }

  void _onFrame(CameraImage image) {
    _seen++;
    if (_busy) return;
    _busy = true;
    try {
      final input = _toInput(image);
      final output = List.generate(1, (_) => List.filled(7, 0.0));
      _interpreter!.run(input, output);
      _processed++;
    } catch (_) {
      // skip this frame
    } finally {
      _busy = false;
    }
  }

  // Takes the brightness (Y) plane and shrinks it to 48x48, the model's input size.
  List<List<List<List<double>>>> _toInput(CameraImage image) {
    final plane = image.planes[0];
    final bytes = plane.bytes;
    final rowStride = plane.bytesPerRow;
    final w = image.width;
    final h = image.height;
    return List.generate(
      1,
      (_) => List.generate(48, (r) {
        final y = r * h ~/ 48;
        return List.generate(48, (c) {
          final x = c * w ~/ 48;
          return [bytes[y * rowStride + x] / 255.0];
        });
      }),
    );
  }

  Future<void> _finish() async {
    _timer?.cancel();
    await _controller?.stopImageStream();
    final fps = _processed / 60;
    setState(() {
      _testing = false;
      _status = 'Done. Processed $_processed frames in 60 seconds, '
          'about ${fps.toStringAsFixed(1)} frames per second. '
          'Camera delivered $_seen frames.';
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller?.dispose();
    _interpreter?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _controller != null && _controller!.value.isInitialized;
    return Scaffold(
      appBar: AppBar(title: const Text('Camera speed test')),
      body: Column(
        children: [
          if (ready) SizedBox(height: 300, child: CameraPreview(_controller!)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_status, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: (ready && !_testing) ? _start : null,
                  child: const Text('Start 60-second test'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}