import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_map_limit/features/traffic_sign/presentation/providers/traffic_sign_provider.dart';
import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';

class TrafficSignPage extends ConsumerStatefulWidget {
  const TrafficSignPage({super.key});

  @override
  ConsumerState<TrafficSignPage> createState() => _TrafficSignPageState();
}

class _TrafficSignPageState extends ConsumerState<TrafficSignPage> {
  @override
  void initState() {
    super.initState();
    // Initialize ONNX service and camera
    Future.microtask(() {
      ref.read(onnxServiceInitProvider);
      ref.read(cameraControllerProvider);
    });
  }

  @override
  void dispose() {
    // Stop image stream khi leaving page để tránh callback sau dispose
    try {
      final cameraController = ref.read(cameraControllerProvider).valueOrNull;
      if (cameraController?.value.isStreamingImages ?? false) {
        cameraController?.stopImageStream();
        debugPrint('✅ Image stream stopped');
      }
    } catch (e) {
      debugPrint('⚠️ Error stopping image stream: $e');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onnxServiceInit = ref.watch(onnxServiceInitProvider);
    final cameraValue = ref.watch(cameraControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Traffic Sign Recognition'),
      ),
      body: onnxServiceInit.when(
        data: (_) => cameraValue.when(
          data: (controller) {
            if (!controller.value.isInitialized) {
              return const Center(child: CircularProgressIndicator());
            }

            // Bắt đầu realtime detection với Timer (thay vì analyzer callback)
            // Chỉ start một lần khi controller initialized
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref
                  .read(trafficSignRecognitionProvider.notifier)
                  .startRealtimeDetection(controller);
            });

            return Stack(
              fit: StackFit.expand,
              children: [
                CameraPreview(controller),
                _buildRecognitionOverlay(),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => Center(
            child: Text('Failed to initialize camera: $e'),
          ),
        ),
        loading: () => const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading AI model...'),
            ],
          ),
        ),
        error: (e, s) => Center(
          child: Text('Failed to initialize model: $e'),
        ),
      ),
    );
  }

  Widget _buildRecognitionOverlay() {
    final recognitions = ref.watch(trafficSignRecognitionProvider);
    return recognitions.when(
      data: (data) {
        // Get screen size for proper scaling
        final size = MediaQuery.of(context).size;
        return CustomPaint(
          painter: RecognitionPainter(data, size),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (e, s) => Center(
        child: Container(
          color: Colors.black.withOpacity(0.5),
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Error processing image: $e',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class RecognitionPainter extends CustomPainter {
  final List<Recognition> recognitions;
  final Size imageSize;

  RecognitionPainter(this.recognitions, this.imageSize);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..color = Colors.greenAccent;

    final backgroundPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.black.withOpacity(0.7);

    final textStyle = TextStyle(
      color: Colors.white,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );

    for (var recognition in recognitions) {
      // The recognition location is normalized 0-1
      final rect = Rect.fromLTWH(
        recognition.location.left * size.width,
        recognition.location.top * size.height,
        recognition.location.width * size.width,
        recognition.location.height * size.height,
      );

      // Draw bounding box
      canvas.drawRect(rect, paint);

      // Draw label with background
      final textSpan = TextSpan(
        text:
            '${recognition.label} ${(recognition.score * 100).toStringAsFixed(0)}%',
        style: textStyle,
      );
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout(
        minWidth: 0,
        maxWidth: size.width,
      );

      final offset = Offset(rect.left, rect.top - textPainter.height - 4);
      final bgRect = Rect.fromLTWH(
        offset.dx,
        offset.dy,
        textPainter.width + 8,
        textPainter.height + 4,
      );

      canvas.drawRect(bgRect, backgroundPaint);
      textPainter.paint(canvas, offset.translate(4, 2));
    }
  }

  @override
  bool shouldRepaint(covariant RecognitionPainter oldDelegate) {
    return oldDelegate.recognitions != recognitions;
  }
}
