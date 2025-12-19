import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../traffic_sign/presentation/providers/map_traffic_sign_provider.dart';

/// Widget hiển thị preview camera nhỏ ở góc màn hình
class CameraPreviewWidget extends ConsumerStatefulWidget {
  /// Callback khi camera được khởi tạo thành công
  final void Function(CameraController controller)? onCameraReady;

  /// Có tự động bắt đầu detection không
  final bool autoStartDetection;

  const CameraPreviewWidget({
    super.key,
    this.onCameraReady,
    this.autoStartDetection = true,
  });

  @override
  ConsumerState<CameraPreviewWidget> createState() =>
      _CameraPreviewWidgetState();
}

class _CameraPreviewWidgetState extends ConsumerState<CameraPreviewWidget> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final cameraAsync = ref.watch(mapCameraControllerProvider);

    return cameraAsync.when(
      loading: () => _buildLoadingWidget(),
      error: (error, stack) => _buildErrorWidget(error.toString()),
      data: (controller) {
        // Khởi tạo detection khi camera sẵn sàng
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (widget.autoStartDetection) {
            ref
                .read(mapTrafficSignProvider.notifier)
                .startDetection(controller);
          }
          widget.onCameraReady?.call(controller);
        });

        return _buildCameraPreview(controller);
      },
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      width: 80,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget(String error) {
    return Container(
      width: 80,
      height: 100,
      decoration: BoxDecoration(
        color: Colors.red.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade300),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.videocam_off, color: Colors.red.shade400, size: 24),
          const SizedBox(height: 4),
          Text(
            'Lỗi cam',
            style: TextStyle(
              fontSize: 10,
              color: Colors.red.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview(CameraController controller) {
    final size = _isExpanded ? 160.0 : 80.0;
    final height = _isExpanded ? 200.0 : 100.0;

    return GestureDetector(
      onTap: () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: height,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Camera preview
              CameraPreview(controller),

              // Overlay với thông tin
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'REC',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Icon mở rộng/thu nhỏ
              Positioned(
                bottom: 4,
                right: 4,
                child: Icon(
                  _isExpanded ? Icons.fullscreen_exit : Icons.fullscreen,
                  color: Colors.white70,
                  size: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nút toggle detection on/off
class DetectionToggleButton extends ConsumerWidget {
  const DetectionToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mapTrafficSignProvider);
    final isActive = state.isCameraActive;

    return FloatingActionButton.small(
      heroTag: 'detection_toggle',
      onPressed: () async {
        if (isActive) {
          ref.read(mapTrafficSignProvider.notifier).stopDetection();
        } else {
          // Lấy camera controller và bắt đầu detection
          final cameraAsync = ref.read(mapCameraControllerProvider);
          cameraAsync.whenData((controller) {
            ref
                .read(mapTrafficSignProvider.notifier)
                .startDetection(controller);
          });
        }
      },
      backgroundColor: isActive ? Colors.red : Colors.green,
      child: Icon(
        isActive ? Icons.visibility_off : Icons.visibility,
        color: Colors.white,
      ),
    );
  }
}
