import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../traffic_sign/presentation/providers/map_traffic_sign_provider.dart';

/// Widget hiển thị banner cảnh báo tốc độ trên bản đồ
class SpeedWarningBanner extends ConsumerStatefulWidget {
  const SpeedWarningBanner({super.key});

  @override
  ConsumerState<SpeedWarningBanner> createState() => _SpeedWarningBannerState();
}

class _SpeedWarningBannerState extends ConsumerState<SpeedWarningBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<double>(begin: -100, end: 0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trafficSignState = ref.watch(mapTrafficSignProvider);
    final warning = trafficSignState.currentWarning;

    // Animate in/out based on warning state
    if (warning != null) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }

    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        if (_animationController.value == 0 && warning == null) {
          return const SizedBox.shrink();
        }

        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: warning != null
                ? _buildBanner(context, warning, ref)
                : const SizedBox.shrink(),
          ),
        );
      },
    );
  }

  Widget _buildBanner(
      BuildContext context, SpeedWarning warning, WidgetRef ref) {
    final isOverSpeed = warning.type == SpeedWarningType.overSpeed;
    final backgroundColor =
        isOverSpeed ? Colors.red.shade600 : Colors.green.shade600;
    final iconData = isOverSpeed ? Icons.warning_rounded : Icons.check_circle;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: backgroundColor.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            ref.read(mapTrafficSignProvider.notifier).dismissWarning();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon biển báo tốc độ
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.red,
                      width: 4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '${warning.speedLimit}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Nội dung cảnh báo
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            iconData,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isOverSpeed ? 'VƯỢT TỐC ĐỘ!' : 'TỐC ĐỘ AN TOÀN',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        warning.message,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.95),
                          fontSize: 12,
                          height: 1.3,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildSpeedChip(
                            'Giới hạn',
                            '${warning.speedLimit} km/h',
                            Colors.white.withOpacity(0.2),
                          ),
                          _buildSpeedChip(
                            'Hiện tại',
                            '${warning.currentSpeed.toStringAsFixed(0)} km/h',
                            isOverSpeed
                                ? Colors.yellow.withOpacity(0.3)
                                : Colors.white.withOpacity(0.2),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Nút đóng
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () {
                    ref.read(mapTrafficSignProvider.notifier).dismissWarning();
                  },
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedChip(String label, String value, Color backgroundColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 10,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget hiển thị trạng thái detection (nhỏ gọn)
class DetectionStatusIndicator extends ConsumerWidget {
  const DetectionStatusIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mapTrafficSignProvider);

    if (!state.isCameraActive) {
      return const SizedBox.shrink();
    }

    Color indicatorColor;
    String statusText;
    IconData iconData;

    if (state.isInCooldown) {
      indicatorColor = Colors.orange;
      statusText = 'Đang chờ...';
      iconData = Icons.hourglass_empty;
    } else if (state.isProcessing) {
      indicatorColor = Colors.blue;
      statusText = 'Đang quét...';
      iconData = Icons.radar;
    } else {
      indicatorColor = Colors.green;
      statusText = 'Sẵn sàng';
      iconData = Icons.visibility;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated indicator
          _AnimatedStatusDot(color: indicatorColor),
          const SizedBox(width: 6),
          Icon(iconData, size: 14, color: indicatorColor),
          const SizedBox(width: 4),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedStatusDot extends StatefulWidget {
  final Color color;

  const _AnimatedStatusDot({required this.color});

  @override
  State<_AnimatedStatusDot> createState() => _AnimatedStatusDotState();
}

class _AnimatedStatusDotState extends State<_AnimatedStatusDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.5 + _controller.value * 0.5),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.4),
                blurRadius: 4 * _controller.value,
                spreadRadius: 1 * _controller.value,
              ),
            ],
          ),
        );
      },
    );
  }
}
