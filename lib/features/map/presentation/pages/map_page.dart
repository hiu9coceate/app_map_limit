import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain/entities/location.dart';
import '../providers/location_provider.dart';
import '../providers/map_controller_provider.dart';
import '../widgets/map_widget.dart';
import '../widgets/permission_dialog.dart';
import '../widgets/location_service_dialog.dart';
import '../widgets/speed_display_widget.dart';
import '../widgets/speed_warning_banner.dart';
import '../widgets/camera_preview_widget.dart';
import '../../../traffic_sign/presentation/providers/map_traffic_sign_provider.dart';

/// Trang chính hiển thị bản đồ
class MapPage extends ConsumerStatefulWidget {
  const MapPage({Key? key}) : super(key: key);

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> with WidgetsBindingObserver {
  bool _isOnnxInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Kiểm tra quyền và dịch vụ định vị khi mở app
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkLocationAndInitialize();
        _initializeOnnxService();
      }
    });
  }

  /// Khởi tạo ONNX service cho traffic sign detection
  Future<void> _initializeOnnxService() async {
    try {
      await ref.read(onnxServiceMapInitProvider.future);
      if (mounted) {
        setState(() {
          _isOnnxInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('❌ Lỗi khởi tạo ONNX: $e');
    }
  }

  @override
  void dispose() {
    // Dừng detection khi dispose
    ref.read(mapTrafficSignProvider.notifier).stopDetection();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Khi quay lại app, kiểm tra lại dịch vụ định vị
    if (state == AppLifecycleState.resumed) {
      _checkLocationServiceAndContinue();
    }
  }

  /// Kiểm tra quyền và dịch vụ định vị, sau đó khởi tạo
  Future<void> _checkLocationAndInitialize() async {
    // Bước 1: Kiểm tra quyền
    final hasPermission = await _checkAndRequestPermission();
    if (!hasPermission) return;

    // Bước 2: Kiểm tra dịch vụ định vị
    final isServiceEnabled = await _checkAndRequestLocationService();
    if (!isServiceEnabled) return;

    // Bước 3: Bắt đầu theo dõi vị trí
    _initializeLocation();
  }

  /// Kiểm tra và yêu cầu quyền định vị
  Future<bool> _checkAndRequestPermission() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        // Hiện popup riêng giải thích
        if (!mounted) return false;

        final shouldRequest = await PermissionDialog.show(
          context,
          onAllowPressed: () {},
        );

        if (shouldRequest != true) {
          _showPermissionDeniedMessage();
          return false;
        }

        // Yêu cầu quyền từ hệ thống Android
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return false;
        _showPermissionDeniedForeverDialog();
        return false;
      }

      if (permission == LocationPermission.denied) {
        // Người dùng từ chối quyền
        if (!mounted) return false;
        _showPermissionDeniedMessage();
        return false;
      }

      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi kiểm tra quyền: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// Kiểm tra và yêu cầu bật dịch vụ định vị
  Future<bool> _checkAndRequestLocationService() async {
    try {
      bool isEnabled = await Geolocator.isLocationServiceEnabled();

      if (!isEnabled) {
        if (!mounted) return false;

        // Hiện popup riêng yêu cầu bật GPS
        final shouldOpen = await LocationServiceDialog.show(context);

        if (shouldOpen != true) {
          _showLocationServiceDisabledMessage();
          return false;
        }

        // Đợi người dùng quay lại và kiểm tra lại
        await Future.delayed(const Duration(milliseconds: 500));
        isEnabled = await Geolocator.isLocationServiceEnabled();

        if (!isEnabled) {
          _showLocationServiceDisabledMessage();
          return false;
        }
      }

      return isEnabled;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi kiểm tra dịch vụ định vị: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  /// Kiểm tra lại dịch vụ định vị và tiếp tục nếu đã bật
  Future<void> _checkLocationServiceAndContinue() async {
    final isEnabled = await Geolocator.isLocationServiceEnabled();
    if (isEnabled) {
      _initializeLocation();
    }
  }

  /// Khởi tạo và bắt đầu theo dõi vị trí
  Future<void> _initializeLocation() async {
    try {
      // Lấy vị trí hiện tại lần đầu
      final currentLocation = await ref.read(currentLocationProvider.future);
      ref
          .read(mapControllerProvider.notifier)
          .setCurrentLocation(currentLocation);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi lấy vị trí: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Hiển thị thông báo khi từ chối quyền
  void _showPermissionDeniedMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cần cấp quyền truy cập vị trí để sử dụng ứng dụng'),
        duration: Duration(seconds: 3),
        backgroundColor: Colors.orange,
      ),
    );
  }

  /// Hiển thị dialog khi quyền bị từ chối vĩnh viễn
  void _showPermissionDeniedForeverDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quyền định vị bị từ chối'),
        content: const Text(
          'Bạn đã từ chối quyền truy cập vị trí. Vui lòng vào Cài đặt > Ứng dụng > App Map > Quyền để cấp quyền.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Geolocator.openAppSettings();
            },
            child: const Text('Mở cài đặt'),
          ),
        ],
      ),
    );
  }

  /// Hiển thị thông báo khi dịch vụ định vị bị tắt
  void _showLocationServiceDisabledMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vui lòng bật dịch vụ định vị để sử dụng ứng dụng'),
        duration: Duration(seconds: 3),
        backgroundColor: Colors.orange,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Lắng nghe stream location - CẬP NHẬT LIÊN TỤC
    ref.listen(watchLocationProvider, (previous, next) {
      next.when(
        data: (location) {
          // Cập nhật ngay lập tức
          ref.read(mapControllerProvider.notifier).setCurrentLocation(location);
          ref.read(mapControllerProvider.notifier).setError(null);
        },
        loading: () {},
        error: (error, stack) {
          // Bỏ qua lỗi về quyền vì đã xử lý ở popup
          final errorMsg = error.toString();
          if (!errorMsg.contains('permission') &&
              !errorMsg.contains('denied') &&
              !errorMsg.contains('LocationPermissionDeniedException')) {
            ref.read(mapControllerProvider.notifier).setError(errorMsg);
          }
        },
      );
    });

    final mapState = ref.watch(mapControllerProvider);

    // Cập nhật vị trí cho traffic sign provider
    if (mapState.currentLocation != null) {
      ref.read(mapTrafficSignProvider.notifier).updateCurrentLocation(
            mapState.currentLocation!,
          );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bản đồ'),
        elevation: 0,
        centerTitle: true,
        actions: [
          // Detection status indicator
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Center(child: DetectionStatusIndicator()),
          ),
          // Debug info
          if (mapState.currentLocation != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${mapState.currentLocation!.speedKmh.toStringAsFixed(1)} km/h',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          // Bản đồ chính
          MapWidget(
            initialLocation: Location(
              latitude: 10.8231,
              longitude: 106.6797,
            ),
            onMapReady: () {
              // Gọi khi bản đồ sẵn sàng
            },
          ),

          // Hiển thị loading
          if (mapState.isLoading)
            Container(
              color: Colors.black26,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),

          // Hiển thị tốc độ realtime
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: const SpeedDisplayWidget(),
          ),

          // Banner cảnh báo biển báo tốc độ
          const Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: SpeedWarningBanner(),
          ),

          // Camera preview nhỏ ở góc phải dưới
          if (_isOnnxInitialized)
            Positioned(
              right: 16,
              bottom: 160,
              child: CameraPreviewWidget(
                autoStartDetection: true,
                onCameraReady: (controller) {
                  debugPrint('📷 Camera ready for detection');
                },
              ),
            ),

          // Nút toggle detection
          if (_isOnnxInitialized)
            const Positioned(
              right: 16,
              bottom: 270,
              child: DetectionToggleButton(),
            ),

          // Hiển thị lỗi
          if (mapState.errorMessage != null)
            Positioned(
              top: 220,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        mapState.errorMessage!,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        ref.read(mapControllerProvider.notifier).setError(null);
                      },
                      child: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
