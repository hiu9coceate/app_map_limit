import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

/// Dialog yêu cầu bật dịch vụ định vị
class LocationServiceDialog extends StatelessWidget {
  final VoidCallback? onCancelPressed;

  const LocationServiceDialog({
    Key? key,
    this.onCancelPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Row(
        children: [
          Icon(
            Icons.location_off,
            color: Colors.orange,
            size: 28,
          ),
          const SizedBox(width: 12),
          const Text('Bật dịch vụ định vị'),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dịch vụ định vị đang tắt',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Vui lòng bật dịch vụ định vị (GPS) trong cài đặt thiết bị để sử dụng tính năng bản đồ.',
            style: TextStyle(color: Colors.black87),
          ),
          SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bạn có thể bật trong: Cài đặt > Vị trí',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancelPressed ?? () => Navigator.of(context).pop(false),
          child: const Text('Hủy'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(context).pop(true);
            // Mở cài đặt định vị
            await Geolocator.openLocationSettings();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Bật định vị'),
        ),
      ],
    );
  }

  /// Hiển thị dialog
  static Future<bool?> show(
    BuildContext context, {
    VoidCallback? onCancelPressed,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => LocationServiceDialog(
        onCancelPressed: onCancelPressed,
      ),
    );
  }
}
