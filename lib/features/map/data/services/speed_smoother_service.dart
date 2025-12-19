import 'kalman_filter_service.dart';

/// Service làm mượt tốc độ - ĐÃ TỐI ƯU
/// Logic 4 bước theo hướng dẫn
class SpeedSmootherService {
  // Ngưỡng tốc độ (đơn vị m/s)
  static const double minSpeedThresholdMps = 0.42; // ~1.5 km/h
  static const double finalCutoffMps = 0.14; // ~0.5 km/h (cắt nhiễu cuối)

  // Ngưỡng độ chính xác GPS
  static const double maxAccuracyThresholdMeters = 20.0;
  static const double mediumAccuracyThresholdMeters = 10.0;

  final KalmanFilterService _kalmanFilter = KalmanFilterService();
  int _lowSpeedCounter = 0;

  /// BƯỚC 1, 2, 3, 4: Xử lý tốc độ theo logic mới
  double smoothSpeed(
    double rawSpeedMps,
    double? accuracyMeters,
    bool isMoving,
  ) {
    // === BƯỚC 1: Kiểm tra Accelerometer ===
    if (!isMoving) {
      // Cưỡng ép về 0 ngay lập tức khi đứng yên (theo cảm biến)
      _kalmanFilter.reset();
      _lowSpeedCounter = 0;
      return 0.0;
    }

    // === BƯỚC 2: Xử lý Tín hiệu đầu vào ===

    // Kiểm tra độ chính xác GPS quá kém
    if (accuracyMeters != null && accuracyMeters > maxAccuracyThresholdMeters) {
      // GPS không đáng tin, giữ giá trị trước hoặc về 0
      _lowSpeedCounter++;
      if (_lowSpeedCounter >= 2) {
        _kalmanFilter.reset();
        return 0.0;
      }
      return _kalmanFilter.filter(0.0); // Đẩy về 0 dần
    }

    // Điều chỉnh noise của Kalman dựa trên độ chính xác
    if (accuracyMeters != null &&
        accuracyMeters > mediumAccuracyThresholdMeters) {
      _kalmanFilter.increaseMeasurementNoise();
    } else {
      _kalmanFilter.resetMeasurementNoise();
    }

    double inputSpeed = rawSpeedMps;

    // Kiểm tra tốc độ thấp
    if (rawSpeedMps < minSpeedThresholdMps) {
      _lowSpeedCounter++;

      // Đếm đủ 2 lần -> Xác nhận dừng
      if (_lowSpeedCounter >= 2) {
        _kalmanFilter.reset();
        _lowSpeedCounter = 0;
        return 0.0;
      }

      // QUAN TRỌNG: Nạp 0 vào Kalman để kéo đồ thị xuống nhanh
      // Thay vì giữ giá trị cũ
      inputSpeed = 0.0;
    } else {
      // Tốc độ cao, reset counter
      _lowSpeedCounter = 0;
    }

    // === BƯỚC 3: Bộ lọc Kalman (với Process Noise cao) ===
    double smoothedSpeed = _kalmanFilter.filter(inputSpeed);

    // === BƯỚC 4: Cắt nhiễu cuối cùng ===
    if (smoothedSpeed < finalCutoffMps) {
      smoothedSpeed = 0.0;
    }

    return smoothedSpeed;
  }

  void reset() {
    _lowSpeedCounter = 0;
    _kalmanFilter.reset();
  }
}
