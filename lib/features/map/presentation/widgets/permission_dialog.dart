import 'package:flutter/material.dart';

/// Dialog yêu cầu cấp quyền định vị
class PermissionDialog extends StatelessWidget {
  final VoidCallback onAllowPressed;
  final VoidCallback? onCancelPressed;

  const PermissionDialog({
    Key? key,
    required this.onAllowPressed,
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
            Icons.location_on,
            color: Theme.of(context).primaryColor,
            size: 28,
          ),
          const SizedBox(width: 12),
          const Text('Cấp quyền định vị'),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ứng dụng cần quyền truy cập vị trí để:',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.map, size: 20, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(child: Text('Hiển thị vị trí của bạn trên bản đồ')),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.speed, size: 20, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(child: Text('Theo dõi tốc độ di chuyển')),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.navigation, size: 20, color: Colors.blue),
              SizedBox(width: 8),
              Expanded(child: Text('Cung cấp chỉ dẫn đường đi')),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onCancelPressed ?? () => Navigator.of(context).pop(false),
          child: const Text('Từ chối'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(true);
            onAllowPressed();
          },
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Cho phép'),
        ),
      ],
    );
  }

  /// Hiển thị dialog
  static Future<bool?> show(
    BuildContext context, {
    required VoidCallback onAllowPressed,
    VoidCallback? onCancelPressed,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PermissionDialog(
        onAllowPressed: onAllowPressed,
        onCancelPressed: onCancelPressed,
      ),
    );
  }
}
