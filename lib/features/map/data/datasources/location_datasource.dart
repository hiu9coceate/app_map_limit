import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../domain/entities/location.dart';
import '../services/speed_calculator_service.dart';

abstract class LocationDataSource {
  Future<Location> getCurrentLocation();
  Stream<Location> watchCurrentLocation();
  Future<bool> requestLocationPermission();
  Future<bool> isLocationServiceEnabled();
  void dispose();
}

class LocationDataSourceImpl implements LocationDataSource {
  final SpeedCalculatorService _speedCalculator = SpeedCalculatorService();

  LocationDataSourceImpl() {
    // _motionDetector.startListening();
  }

  @override
  Future<Location> getCurrentLocation() async {
    final isEnabled = await Geolocator.isLocationServiceEnabled();
    if (!isEnabled) {
      throw LocationServiceDisabledException(
          'Dịch vụ định vị bị tắt. Vui lòng bật dịch vụ định vị.');
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
      timeLimit: const Duration(seconds: 10),
    );

    return _convertPositionToLocation(position);
  }

  @override
  Stream<Location> watchCurrentLocation() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings)
        .map((position) => _convertPositionToLocation(position));
  }

  @override
  Future<bool> requestLocationPermission() async {
    final status = await Geolocator.requestPermission();
    return status == LocationPermission.whileInUse ||
        status == LocationPermission.always;
  }

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  /// Chuyển đổi Position sang Location
  /// Bỏ làm mượt, ưu tiên tốc độ tức thì và thêm ngưỡng tốc độ tối thiểu
  Location _convertPositionToLocation(Position position) {
    final rawSpeedMps = _speedCalculator.calculateSpeed(position);

    // Ngưỡng tốc độ tối thiểu (m/s). Dưới ngưỡng này coi như là 0.
    // 0.83 m/s ≈ 3 km/h.
    const double minSpeedThresholdMps = 0.83;

    final finalSpeedMps =
        rawSpeedMps < minSpeedThresholdMps ? 0.0 : rawSpeedMps;

    return Location(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
      speed: finalSpeedMps, // Sử dụng tốc độ đã qua xử lý ngưỡng
      timestamp: position.timestamp,
    );
  }

  @override
  void dispose() {
    // _motionDetector.dispose();
  }
}

/// Exception khi dịch vụ định vị bị tắt
class LocationServiceDisabledException implements Exception {
  final String message;
  LocationServiceDisabledException(this.message);

  @override
  String toString() => 'LocationServiceDisabledException: $message';
}

/// Exception khi từ chối quyền truy cập vị trí
class LocationPermissionDeniedException implements Exception {
  final String message;
  LocationPermissionDeniedException(this.message);

  @override
  String toString() => 'LocationPermissionDeniedException: $message';
}
