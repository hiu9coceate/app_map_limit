import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';
import 'package:app_map_limit/features/traffic_sign/data/services/onnx_detector_service.dart';

// Provider cho ONNX service
final onnxServiceProvider = Provider<OnnxDetectorService>((ref) {
  final service = OnnxDetectorService();
  ref.onDispose(() => service.dispose());
  return service;
});

// Provider để khởi tạo ONNX service
final onnxServiceInitProvider = FutureProvider<void>((ref) async {
  final service = ref.watch(onnxServiceProvider);
  await service.initialize();
});

final cameraControllerProvider =
    FutureProvider.autoDispose<CameraController>((ref) async {
  final cameras = await availableCameras();
  if (cameras.isEmpty) {
    throw Exception('No cameras found');
  }
  final camera = cameras.first;
  final controller = CameraController(
    camera,
    ResolutionPreset.high, // 720p
    enableAudio: false,
    imageFormatGroup: ImageFormatGroup.yuv420,
  );

  await controller.initialize();

  // Auto focus và giảm exposure để tăng shutter speed (ít bị mờ)
  await controller.setFocusMode(FocusMode.auto);
  await controller.setExposureMode(ExposureMode.auto);
  // Giảm độ sáng thêm để tăng shutter speed, giảm motion blur
  await controller.setExposureOffset(-2.0);

  ref.onDispose(() {
    controller.dispose();
  });

  return controller;
});

final trafficSignRecognitionProvider = StateNotifierProvider.autoDispose<
    TrafficSignRecognitionNotifier, AsyncValue<List<Recognition>>>((ref) {
  final onnxService = ref.watch(onnxServiceProvider);
  return TrafficSignRecognitionNotifier(onnxService);
});

class TrafficSignRecognitionNotifier
    extends StateNotifier<AsyncValue<List<Recognition>>> {
  final OnnxDetectorService _onnxService;
  bool _isProcessing = false;
  Timer? _detectionTimer;
  CameraController? _currentController;
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  double _currentMovement = 0.0;

  // Ngưỡng rung cho phép (m/s²) - yêu cầu ổn định hơn
  static const double _movementThreshold = 10.0;

  TrafficSignRecognitionNotifier(this._onnxService)
      : super(const AsyncValue.loading()) {
    // Lắng nghe sensor để theo dõi độ rung
    _startSensorMonitoring();
  }

  // Bắt đầu theo dõi sensor
  void _startSensorMonitoring() {
    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      // Tính magnitude của gia tốc (độ rung)
      final magnitude =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      _currentMovement = magnitude;
    });
  }

  // Kiểm tra camera có ổn định không
  bool get _isCameraStable => _currentMovement < _movementThreshold;

  // Bắt đầu realtime detection với Timer
  void startRealtimeDetection(CameraController controller) {
    _currentController = controller;

    // Dừng timer cũ nếu có
    _detectionTimer?.cancel();

    // Tạo timer mới: chụp ảnh mỗi 1 giây (nhanh hơn)
    _detectionTimer = Timer.periodic(const Duration(milliseconds: 1000), (_) {
      // CHỈ CHỤP KHI: không đang xử lý + camera initialized + camera ổn định
      if (!_isProcessing && controller.value.isInitialized && _isCameraStable) {
        _captureAndDetect(controller);
      }
    });
  }

  // Dừng realtime detection
  void stopRealtimeDetection() {
    _detectionTimer?.cancel();
    _detectionTimer = null;
    _currentController = null;
  }

  Future<void> _captureAndDetect(CameraController controller) async {
    if (_isProcessing) return;

    _isProcessing = true;

    try {
      // Clear kết quả cũ ngay để UI không bị "đứng" với detection cũ
      state = const AsyncValue.data([]);

      // Chụp ảnh tạm
      final tempDir = await getTemporaryDirectory();
      final imagePath =
          '${tempDir.path}/temp_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final XFile imageFile = await controller.takePicture();

      // Copy sang file tạm
      await File(imageFile.path).copy(imagePath);
      final file = File(imagePath);

      // Detect từ file
      final detections = await _onnxService.detectObjects(file);

      // Xóa file tạm
      try {
        await file.delete();
      } catch (_) {}

      // Đọc lại ảnh để lấy kích thước
      final imageBytes = await File(imageFile.path).readAsBytes();
      final image = img.decodeImage(imageBytes);

      if (image != null) {
        final imageWidth = image.width.toDouble();
        final imageHeight = image.height.toDouble();

        // Convert sang Recognition
        final recognitions = detections.map((detection) {
          return Recognition(
            location: Rect.fromLTWH(
              detection.boundingBox.x / imageWidth,
              detection.boundingBox.y / imageHeight,
              detection.boundingBox.width / imageWidth,
              detection.boundingBox.height / imageHeight,
            ),
            label: detection.label,
            score: detection.confidence,
          );
        }).toList();

        state = AsyncValue.data(recognitions);
      }
    } catch (e) {
      debugPrint('❌ Error trong _captureAndDetect: $e');
      state = AsyncValue.data([]);
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> processCameraImage(CameraImage cameraImage,
      CameraController controller, int modelWidth, int modelHeight) async {
    // ⚠️ KHÔNG SỬ DỤNG - realtime detection dùng Timer + takePicture
    return;
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  Future<void> _processFrameAsync(
      CameraImage cameraImage, CameraController controller) async {
    try {
      // ⚠️ Kiểm tra kỹ càng tất cả dữ liệu image ngay đầu
      if (cameraImage.planes.isEmpty) {
        _isProcessing = false;
        return;
      }

      // Kiểm tra từng plane
      for (final plane in cameraImage.planes) {
        if (plane.bytes.isEmpty) {
          _isProcessing = false;
          return;
        }
      }

      // Kiểm tra controller vẫn initialize
      if (!controller.value.isInitialized) {
        _isProcessing = false;
        return;
      }

      // Convert camera image to img.Image
      // compute() runs in isolate, an exception here won't crash the main thread
      final img.Image? convertedImage = await compute(
        _convertCameraImageToImage,
        {
          'cameraImage': cameraImage,
          'rotation': controller.description.sensorOrientation,
        },
      );

      if (convertedImage == null) {
        state = const AsyncValue.data([]);
        _isProcessing = false;
        return;
      }

      // � KIỂM TRA CHẤT LƯỢNG ẢNH TRONG ISOLATE (không block camera)
      final imageQuality = await compute(
        _calculateImageQualityInIsolate,
        convertedImage,
      );

      // Nếu ảnh quá mờ, bỏ qua
      if (imageQuality < 200.0) {
        state = const AsyncValue.data([]);
        _isProcessing = false;
        return;
      }

      // �📸 RUN DETECTION - Với lọc ảnh mờ tích hợp sẵn
      final detections = await _onnxService.detectFromImageData(
        convertedImage,
        enableClassifier: true, // Bật classifier để phân loại tốc độ
      );

      // Convert DetectionResult to Recognition with normalized coordinates (0-1)
      final imageWidth = convertedImage.width.toDouble();
      final imageHeight = convertedImage.height.toDouble();

      final recognitions = detections.map((detection) {
        return Recognition(
          location: Rect.fromLTWH(
            detection.boundingBox.x / imageWidth,
            detection.boundingBox.y / imageHeight,
            detection.boundingBox.width / imageWidth,
            detection.boundingBox.height / imageHeight,
          ),
          label: detection.label,
          score: detection.confidence,
        );
      }).toList();

      state = AsyncValue.data(recognitions);
    } catch (e, s) {
      // Catch mọi lỗi, log nhưng không crash
      debugPrint('❌ Error trong _processFrameAsync: $e\n$s');
      state = AsyncValue.data([]); // Return empty instead of error state
    } finally {
      _isProcessing = false;
    }
  }
}

// Convert camera image to img.Image in compute isolate
Future<img.Image?> _convertCameraImageToImage(
    Map<String, dynamic> context) async {
  try {
    final CameraImage cameraImage = context['cameraImage'];
    final int rotation = context['rotation'];

    // Kiểm tra planes không bị null
    if (cameraImage.planes.length < 3) {
      debugPrint('❌ CameraImage planes invalid');
      return null;
    }

    // Convert YUV420 to RGB
    final img.Image? convertedImage = _convertYUV420ToImage(cameraImage);
    if (convertedImage == null) {
      return null;
    }

    // Rotate image
    final img.Image rotatedImage =
        img.copyRotate(convertedImage, angle: rotation);

    return rotatedImage;
  } catch (e) {
    debugPrint('❌ Lỗi convert image: $e');
    return null;
  }
}

img.Image? _convertYUV420ToImage(CameraImage image) {
  try {
    // Kiểm tra planes valid
    if (image.planes.length < 3) {
      debugPrint('❌ Invalid planes count: ${image.planes.length}');
      return null;
    }

    final int width = image.width;
    final int height = image.height;

    // Kiểm tra planes[1] valid
    if (image.planes[1].bytes.isEmpty || image.planes[1].bytesPerRow == 0) {
      debugPrint('❌ Invalid UV plane data');
      return null;
    }

    final int uvRowStride = image.planes[1].bytesPerRow;
    final int uvPixelStride = image.planes[1].bytesPerPixel ?? 1;

    final yPlane = image.planes[0].bytes;
    final uPlane = image.planes[1].bytes;
    final vPlane = image.planes[2].bytes;

    // Kiểm tra data không bị null
    if (yPlane.isEmpty || uPlane.isEmpty || vPlane.isEmpty) {
      debugPrint('❌ Empty plane data');
      return null;
    }

    final outImg = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int yIndex = y * width + x;

        // Kiểm tra bounds trước khi access
        if (yIndex >= yPlane.length) continue;

        final int uvIndex = (y ~/ 2) * uvRowStride + (x ~/ 2) * uvPixelStride;

        // Kiểm tra UV bounds
        if (uvIndex >= uPlane.length || uvIndex >= vPlane.length) {
          continue;
        }

        final int yValue = yPlane[yIndex];
        final int uValue = uPlane[uvIndex];
        final int vValue = vPlane[uvIndex];

        final int r = yValue + (1.402 * (vValue - 128)).round();
        final int g =
            (yValue - (0.344136 * (uValue - 128)) - (0.714136 * (vValue - 128)))
                .round();
        final int b = yValue + (1.772 * (uValue - 128)).round();

        outImg.setPixelRgba(
            x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255), 255);
      }
    }
    return outImg;
  } catch (e) {
    debugPrint("❌ Lỗi convert YUV420: $e");
    return null;
  }
}

// Tính chất lượng ảnh trong isolate (để không block camera callback)
Future<double> _calculateImageQualityInIsolate(img.Image image) async {
  try {
    if (image.width < 10 || image.height < 10) {
      return 200; // Default pass
    }

    // ⚡ Resize xuống 30x30 để cực nhanh
    final resized = img.copyResize(image, width: 30, height: 30);
    if (resized == null) return 200;

    double variance = 0;
    int count = 0;

    // ⚡ Chỉ check center 80% mỗi 4 pixel
    for (int y = 3; y < 27; y += 4) {
      for (int x = 3; x < 27; x += 4) {
        final center = resized.getPixel(x, y);
        final top = resized.getPixel(x, y - 1);
        final bottom = resized.getPixel(x, y + 1);
        final left = resized.getPixel(x - 1, y);
        final right = resized.getPixel(x + 1, y);

        if (center == null ||
            top == null ||
            bottom == null ||
            left == null ||
            right == null) continue;

        final cGray = (center.r + center.g + center.b) / 3;
        final tGray = (top.r + top.g + top.b) / 3;
        final bGray = (bottom.r + bottom.g + bottom.b) / 3;
        final lGray = (left.r + left.g + left.b) / 3;
        final rGray = (right.r + right.g + right.b) / 3;

        // Laplacian: 4*center - (top + bottom + left + right)
        final laplacian = (4 * cGray - (tGray + bGray + lGray + rGray)).abs();
        variance += laplacian * laplacian;
        count++;
      }
    }

    if (count == 0) return 200;
    return variance / count;
  } catch (e) {
    return 200; // Default pass on error
  }
}
