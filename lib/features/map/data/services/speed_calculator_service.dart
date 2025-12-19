import 'package:geolocator/geolocator.dart';

/// Service tính tốc độ từ GPS - ĐÃ TỐI ƯU
/// Bỏ Moving Average để giảm delay
class SpeedCalculatorService {
  /// Lấy tốc độ thô từ GPS
  /// Ưu tiên dùng tốc độ từ OS nếu hợp lệ
  double calculateSpeed(Position currentPosition) {
    final osSpeed = currentPosition.speed;

    // Sử dụng tốc độ từ OS nếu hợp lệ (0-100 m/s)
    if (osSpeed >= 0 && osSpeed < 100) {
      return osSpeed;
    }

    // Trường hợp OS không cung cấp tốc độ hợp lệ, trả về 0
    return 0.0;
  }

  void reset() {
    // Không cần reset gì vì không lưu state
  }
}
