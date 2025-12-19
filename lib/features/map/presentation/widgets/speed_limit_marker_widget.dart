import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../traffic_sign/presentation/providers/map_traffic_sign_provider.dart';

/// Widget marker cho biển báo tốc độ trên bản đồ
class SpeedLimitMarkerWidget extends StatelessWidget {
  final SpeedLimitMarkerData markerData;

  const SpeedLimitMarkerWidget({
    super.key,
    required this.markerData,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showMarkerDetails(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Biển báo tốc độ
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.red,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                '${markerData.speedLimit}',
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          // Mũi tên chỉ xuống
          CustomPaint(
            size: const Size(10, 6),
            painter: _ArrowPainter(),
          ),
        ],
      ),
    );
  }

  void _showMarkerDetails(BuildContext context) {
    final timeDiff = DateTime.now().difference(markerData.detectedAt);
    String timeAgo;

    if (timeDiff.inMinutes < 1) {
      timeAgo = 'Vừa xong';
    } else if (timeDiff.inMinutes < 60) {
      timeAgo = '${timeDiff.inMinutes} phút trước';
    } else if (timeDiff.inHours < 24) {
      timeAgo = '${timeDiff.inHours} giờ trước';
    } else {
      timeAgo = '${timeDiff.inDays} ngày trước';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red, width: 3),
              ),
              child: Center(
                child: Text(
                  '${markerData.speedLimit}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Text('Biển báo tốc độ'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(
              Icons.speed,
              'Giới hạn tốc độ',
              '${markerData.speedLimit} km/h',
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.access_time,
              'Phát hiện',
              timeAgo,
            ),
            const SizedBox(height: 8),
            _buildInfoRow(
              Icons.location_on,
              'Vị trí',
              '${markerData.location.latitude.toStringAsFixed(5)}, ${markerData.location.longitude.toStringAsFixed(5)}',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Helper function để build markers cho flutter_map
List<Marker> buildSpeedLimitMarkers(List<SpeedLimitMarkerData> markers) {
  return markers.map((markerData) {
    return Marker(
      point: LatLng(
        markerData.location.latitude,
        markerData.location.longitude,
      ),
      width: 40,
      height: 48,
      child: SpeedLimitMarkerWidget(markerData: markerData),
    );
  }).toList();
}
