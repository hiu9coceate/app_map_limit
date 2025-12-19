import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:app_map_limit/features/traffic_sign/data/services/onnx_detector_service.dart';
import 'package:app_map_limit/features/map/domain/entities/location.dart';

/// State class cho việc phát hiện biển báo tốc độ trên bản đồ
class MapTrafficSignState {
  /// Biển báo tốc độ được phát hiện gần nhất
  final SpeedLimitDetection? currentDetection;

  /// Đang trong thời gian cooldown (không xử lý thêm)
  final bool isInCooldown;

  /// Đang xử lý ảnh
  final bool isProcessing;

  /// Thông điệp cảnh báo hiện tại
  final SpeedWarning? currentWarning;

  /// Danh sách các điểm đã phát hiện biển báo (để đánh dấu trên bản đồ)
  final List<SpeedLimitMarkerData> detectedMarkers;

  /// Camera có đang hoạt động không
  final bool isCameraActive;

  /// Trạng thái lỗi
  final String? errorMessage;

  MapTrafficSignState({
    this.currentDetection,
    this.isInCooldown = false,
    this.isProcessing = false,
    this.currentWarning,
    this.detectedMarkers = const [],
    this.isCameraActive = false,
    this.errorMessage,
  });

  MapTrafficSignState copyWith({
    SpeedLimitDetection? currentDetection,
    bool? isInCooldown,
    bool? isProcessing,
    SpeedWarning? currentWarning,
    List<SpeedLimitMarkerData>? detectedMarkers,
    bool? isCameraActive,
    String? errorMessage,
    bool clearDetection = false,
    bool clearWarning = false,
  }) {
    return MapTrafficSignState(
      currentDetection:
          clearDetection ? null : (currentDetection ?? this.currentDetection),
      isInCooldown: isInCooldown ?? this.isInCooldown,
      isProcessing: isProcessing ?? this.isProcessing,
      currentWarning:
          clearWarning ? null : (currentWarning ?? this.currentWarning),
      detectedMarkers: detectedMarkers ?? this.detectedMarkers,
      isCameraActive: isCameraActive ?? this.isCameraActive,
      errorMessage: errorMessage,
    );
  }
}

/// Thông tin phát hiện biển báo tốc độ
class SpeedLimitDetection {
  /// Giới hạn tốc độ được phát hiện (km/h)
  final int speedLimit;

  /// Độ tin cậy của phát hiện (0-1)
  final double confidence;

  /// Thời điểm phát hiện
  final DateTime detectedAt;

  /// Vị trí phát hiện
  final Location? location;

  SpeedLimitDetection({
    required this.speedLimit,
    required this.confidence,
    required this.detectedAt,
    this.location,
  });
}

/// Thông tin cảnh báo tốc độ
class SpeedWarning {
  /// Loại cảnh báo
  final SpeedWarningType type;

  /// Giới hạn tốc độ phát hiện được
  final int speedLimit;

  /// Tốc độ hiện tại
  final double currentSpeed;

  /// Thông điệp cảnh báo (tiếng Việt)
  final String message;

  /// Thời điểm tạo cảnh báo
  final DateTime createdAt;

  SpeedWarning({
    required this.type,
    required this.speedLimit,
    required this.currentSpeed,
    required this.message,
    required this.createdAt,
  });
}

/// Loại cảnh báo tốc độ
enum SpeedWarningType {
  /// Tốc độ an toàn (≤ giới hạn)
  safe,

  /// Vượt tốc độ cho phép
  overSpeed,
}

/// Dữ liệu marker biển báo tốc độ trên bản đồ
class SpeedLimitMarkerData {
  final String id;
  final Location location;
  final int speedLimit;
  final DateTime detectedAt;

  SpeedLimitMarkerData({
    required this.id,
    required this.location,
    required this.speedLimit,
    required this.detectedAt,
  });
}

/// Notifier quản lý phát hiện biển báo tốc độ trên bản đồ
class MapTrafficSignNotifier extends StateNotifier<MapTrafficSignState> {
  final OnnxDetectorService _onnxService;

  /// Timer cho detection loop
  Timer? _detectionTimer;

  /// Timer cho cooldown
  Timer? _cooldownTimer;

  /// Timer cho việc ẩn warning
  Timer? _warningTimer;

  /// Camera controller hiện tại
  CameraController? _cameraController;

  /// Vị trí hiện tại (cập nhật từ location provider)
  Location? _currentLocation;

  /// Subscription cho accelerometer sensor
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  /// Độ rung hiện tại (magnitude của gia tốc)
  double _currentMovement = 0.0;

  // ===== PERFORMANCE CONFIGURATION =====

  /// Khoảng thời gian giữa các lần capture (ms)
  /// - 1500ms: Cân bằng tốt giữa detection và pin
  /// - 1000ms: Nhanh hơn nhưng tốn pin hơn
  /// - 2000ms: Tiết kiệm pin hơn nhưng chậm hơn
  static const int _captureIntervalMs = 1500;

  /// Thời gian cooldown sau khi phát hiện biển báo (ms)
  /// - 15000ms (15s): Đủ thời gian để xe đi qua biển báo
  /// - Ngăn duplicate detection của cùng một biển báo
  static const int _cooldownDurationMs = 15000;

  /// Thời gian hiển thị warning banner (ms)
  static const int _warningDisplayDurationMs = 8000;

  /// Số lượng marker tối đa lưu trên bản đồ
  static const int _maxMarkers = 50;

  /// Ngưỡng rung cho phép (m/s²) - yêu cầu ổn định hơn
  /// Giá trị thấp hơn = yêu cầu ổn định hơn
  static const double _movementThreshold = 10.0;

  MapTrafficSignNotifier(this._onnxService) : super(MapTrafficSignState()) {
    // Bắt đầu theo dõi sensor khi khởi tạo
    _startSensorMonitoring();
  }

  /// Bắt đầu theo dõi accelerometer sensor
  void _startSensorMonitoring() {
    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      // Tính magnitude của gia tốc (độ rung)
      final magnitude =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      _currentMovement = magnitude;
    });
  }

  /// Kiểm tra camera có ổn định không (không rung quá nhiều)
  bool get _isCameraStable => _currentMovement < _movementThreshold;

  /// Cập nhật vị trí hiện tại
  void updateCurrentLocation(Location location) {
    _currentLocation = location;
  }

  /// Bắt đầu detection với camera
  Future<void> startDetection(CameraController controller) async {
    if (!_onnxService.isInitialized) {
      state = state.copyWith(errorMessage: 'Model AI chưa được khởi tạo');
      return;
    }

    _cameraController = controller;
    state = state.copyWith(isCameraActive: true, errorMessage: null);

    // Dừng timer cũ nếu có
    _detectionTimer?.cancel();

    // Bắt đầu detection loop
    _detectionTimer = Timer.periodic(
      Duration(milliseconds: _captureIntervalMs),
      (_) => _processFrame(),
    );

    debugPrint('🚀 MapTrafficSign: Started detection loop');
  }

  /// Dừng detection
  void stopDetection() {
    _detectionTimer?.cancel();
    _detectionTimer = null;
    _cameraController = null;

    state = state.copyWith(
      isCameraActive: false,
      isProcessing: false,
    );

    debugPrint('🛑 MapTrafficSign: Stopped detection');
  }

  /// Xử lý frame từ camera
  Future<void> _processFrame() async {
    // Kiểm tra điều kiện
    if (state.isProcessing ||
        state.isInCooldown ||
        _cameraController == null ||
        !_cameraController!.value.isInitialized) {
      return;
    }

    // Kiểm tra camera có ổn định không (không rung quá nhiều)
    if (!_isCameraStable) {
      debugPrint(
          '📳 MapTrafficSign: Camera không ổn định (movement: ${_currentMovement.toStringAsFixed(2)} m/s²), bỏ qua frame');
      return;
    }

    state = state.copyWith(isProcessing: true);

    try {
      // Chụp ảnh từ camera
      final XFile imageFile = await _cameraController!.takePicture();

      // Đọc ảnh và detect
      final file = File(imageFile.path);
      final detections = await _onnxService.detectObjects(file);

      // Xóa file tạm
      try {
        await file.delete();
      } catch (_) {}

      // Xử lý kết quả detection
      if (detections.isNotEmpty) {
        final bestDetection = detections.first;
        final speedLimit = _parseSpeedLimit(bestDetection.label);

        if (speedLimit != null) {
          debugPrint(
              '🚦 Detected speed limit: $speedLimit km/h (${(bestDetection.confidence * 100).toStringAsFixed(1)}%)');

          // Tạo detection record
          final detection = SpeedLimitDetection(
            speedLimit: speedLimit,
            confidence: bestDetection.confidence,
            detectedAt: DateTime.now(),
            location: _currentLocation,
          );

          // Tạo warning message
          final warning = _createSpeedWarning(speedLimit);

          // Thêm marker lên bản đồ nếu có vị trí
          List<SpeedLimitMarkerData> updatedMarkers = [
            ...state.detectedMarkers
          ];
          if (_currentLocation != null) {
            final marker = SpeedLimitMarkerData(
              id: 'speed_${DateTime.now().millisecondsSinceEpoch}',
              location: _currentLocation!,
              speedLimit: speedLimit,
              detectedAt: DateTime.now(),
            );
            updatedMarkers.add(marker);

            // Giới hạn số lượng marker
            if (updatedMarkers.length > _maxMarkers) {
              updatedMarkers =
                  updatedMarkers.sublist(updatedMarkers.length - _maxMarkers);
            }
          }

          // Cập nhật state
          state = state.copyWith(
            currentDetection: detection,
            currentWarning: warning,
            detectedMarkers: updatedMarkers,
            isProcessing: false,
            isInCooldown: true,
          );

          // Bắt đầu cooldown
          _startCooldown();

          // Tự động ẩn warning sau một khoảng thời gian
          _startWarningTimer();
        } else {
          state = state.copyWith(isProcessing: false);
        }
      } else {
        state = state.copyWith(isProcessing: false);
      }
    } catch (e) {
      debugPrint('❌ MapTrafficSign error: $e');
      state = state.copyWith(isProcessing: false);
    }
  }

  /// Parse số tốc độ từ label
  int? _parseSpeedLimit(String label) {
    // Label thường có dạng: "20", "30", "40", "50", "60", "80", "100", etc.
    final cleanLabel = label.replaceAll(RegExp(r'[^\d]'), '');
    final parsed = int.tryParse(cleanLabel);

    // Kiểm tra tốc độ hợp lệ (5-150 km/h)
    if (parsed != null && parsed >= 5 && parsed <= 150) {
      return parsed;
    }
    return null;
  }

  /// Tạo thông điệp cảnh báo dựa trên tốc độ
  SpeedWarning _createSpeedWarning(int speedLimit) {
    final currentSpeed = _currentLocation?.speedKmh ?? 0;

    if (currentSpeed > speedLimit) {
      // Case A: Vượt tốc độ
      return SpeedWarning(
        type: SpeedWarningType.overSpeed,
        speedLimit: speedLimit,
        currentSpeed: currentSpeed,
        message:
            'phát hiện biển báo tốc độ ${speedLimit}km phía trước. tốc độ di chuyển hiện tại đã vượt mức. cần hạ tốc độ xuống để an toàn hơn.',
        createdAt: DateTime.now(),
      );
    } else {
      // Case B: Tốc độ an toàn
      return SpeedWarning(
        type: SpeedWarningType.safe,
        speedLimit: speedLimit,
        currentSpeed: currentSpeed,
        message:
            'phát hiện biển báo tốc độ ${speedLimit}km phía trước. tốc độ di chuyển hiện tại đang ở mức an toàn.',
        createdAt: DateTime.now(),
      );
    }
  }

  /// Bắt đầu cooldown period
  void _startCooldown() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(
      Duration(milliseconds: _cooldownDurationMs),
      () {
        if (mounted) {
          state = state.copyWith(isInCooldown: false);
          debugPrint('✅ MapTrafficSign: Cooldown ended, resuming detection');
        }
      },
    );
    debugPrint(
        '⏳ MapTrafficSign: Cooldown started (${_cooldownDurationMs / 1000}s)');
  }

  /// Bắt đầu timer ẩn warning
  void _startWarningTimer() {
    _warningTimer?.cancel();
    _warningTimer = Timer(
      Duration(milliseconds: _warningDisplayDurationMs),
      () {
        if (mounted) {
          state = state.copyWith(clearWarning: true);
        }
      },
    );
  }

  /// Xóa warning thủ công (khi người dùng dismiss)
  void dismissWarning() {
    _warningTimer?.cancel();
    state = state.copyWith(clearWarning: true);
  }

  /// Xóa tất cả markers
  void clearMarkers() {
    state = state.copyWith(detectedMarkers: []);
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _cooldownTimer?.cancel();
    _warningTimer?.cancel();
    _accelerometerSubscription?.cancel();
    super.dispose();
  }
}

/// Provider cho MapTrafficSignNotifier
final mapTrafficSignProvider = StateNotifierProvider.autoDispose<
    MapTrafficSignNotifier, MapTrafficSignState>((ref) {
  // Sử dụng ONNX service đã có
  final onnxService = ref.watch(onnxServiceProviderForMap);
  return MapTrafficSignNotifier(onnxService);
});

/// Provider riêng cho ONNX service (tránh conflict với traffic_sign_provider)
final onnxServiceProviderForMap = Provider<OnnxDetectorService>((ref) {
  final service = OnnxDetectorService();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Provider để khởi tạo ONNX service cho map
final onnxServiceMapInitProvider = FutureProvider<void>((ref) async {
  final service = ref.watch(onnxServiceProviderForMap);
  await service.initialize();
});

/// Provider cho camera controller dùng cho detection trên map
final mapCameraControllerProvider =
    FutureProvider.autoDispose<CameraController>((ref) async {
  final cameras = await availableCameras();
  if (cameras.isEmpty) {
    throw Exception('Không tìm thấy camera');
  }

  // Ưu tiên camera sau (rear camera)
  final camera = cameras.firstWhere(
    (c) => c.lensDirection == CameraLensDirection.back,
    orElse: () => cameras.first,
  );

  final controller = CameraController(
    camera,
    ResolutionPreset
        .medium, // Sử dụng medium để cân bằng quality và performance
    enableAudio: false,
    imageFormatGroup: ImageFormatGroup.jpeg,
  );

  await controller.initialize();

  // Cấu hình camera để giảm blur
  await controller.setFocusMode(FocusMode.auto);
  await controller.setExposureMode(ExposureMode.auto);
  // Giảm độ sáng để tăng shutter speed, giảm motion blur
  await controller.setExposureOffset(-2.0);

  ref.onDispose(() {
    controller.dispose();
  });

  return controller;
});
