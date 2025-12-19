/// Kalman Filter - ĐÃ TỐI ƯU
/// Tăng Process Noise để giảm delay khi tăng/giảm tốc độ đột ngột
class KalmanFilterService {
  double _estimate = 0.0;
  double _errorCovariance = 1.0;
  bool _initialized = false;

  // TĂNG Process Noise từ 0.008 lên 0.1 (gấp ~12 lần)
  // Giúp bộ lọc bám sát giá trị thực khi thay đổi đột ngột
  static const double _processNoise = 0.1;

  static const double _defaultMeasurementNoise = 0.15;
  static const double _highMeasurementNoise = 0.25;

  double _measurementNoise = _defaultMeasurementNoise;

  double filter(double measurement) {
    if (!_initialized) {
      _estimate = measurement;
      _initialized = true;
      return _estimate;
    }

    // Prediction: Tăng uncertainty
    _errorCovariance += _processNoise;

    // Update: Tính Kalman Gain
    final kalmanGain =
        _errorCovariance / (_errorCovariance + _measurementNoise);

    // Update estimate
    _estimate = _estimate + kalmanGain * (measurement - _estimate);

    // Update error covariance
    _errorCovariance = (1 - kalmanGain) * _errorCovariance;

    return _estimate;
  }

  void increaseMeasurementNoise() {
    _measurementNoise = _highMeasurementNoise;
  }

  void resetMeasurementNoise() {
    _measurementNoise = _defaultMeasurementNoise;
  }

  void reset() {
    _estimate = 0.0;
    _errorCovariance = 1.0;
    _initialized = false;
    _measurementNoise = _defaultMeasurementNoise;
  }
}
