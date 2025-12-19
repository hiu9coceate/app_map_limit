import 'dart:async';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:math';

/// Service phát hiện chuyển động bằng Accelerometer
/// Sử dụng để cưỡng ép tốc độ về 0 khi đứng yên hoàn toàn
class MotionDetectorService {
  bool _isMoving = false;
  StreamSubscription<AccelerometerEvent>? _subscription;

  // Lưu giá trị gia tốc trước đó
  double _lastMagnitude = 0.0;
  int _staticCounter = 0;

  // Ngưỡng phát hiện đứng yên
  static const double _motionThreshold = 0.5; // m/s²
  static const int _staticCountThreshold = 3; // 3 lần liên tiếp đứng yên

  bool get isMoving => _isMoving;

  void startListening() {
    _subscription = accelerometerEventStream().listen((event) {
      // Tính độ lớn gia tốc tổng hợp
      final magnitude =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);

      // Loại bỏ trọng lực (g ≈ 9.8 m/s²)
      final netAcceleration = (magnitude - 9.8).abs();

      // So sánh với lần đo trước
      final accelerationChange = (netAcceleration - _lastMagnitude).abs();

      if (accelerationChange < _motionThreshold) {
        _staticCounter++;
        if (_staticCounter >= _staticCountThreshold) {
          _isMoving = false; // Đứng yên
        }
      } else {
        _staticCounter = 0;
        _isMoving = true; // Đang chuyển động
      }

      _lastMagnitude = netAcceleration;
    });
  }

  void dispose() {
    _subscription?.cancel();
  }

  void reset() {
    _isMoving = false;
    _staticCounter = 0;
    _lastMagnitude = 0.0;
  }
}
