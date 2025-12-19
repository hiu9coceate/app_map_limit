# Hướng dẫn Kiểm tra Quyền và Dịch vụ Định vị

## Tổng quan

Tính năng này tự động kiểm tra và yêu cầu quyền định vị cũng như dịch vụ định vị khi người dùng mở ứng dụng.

## Luồng hoạt động

### 1. Khi mở app

```
Mở App
  ↓
Kiểm tra quyền định vị
  ↓
Chưa cấp quyền? → Hiện popup yêu cầu quyền
  ↓
Đã có quyền → Kiểm tra dịch vụ định vị
  ↓
Chưa bật GPS? → Hiện popup yêu cầu bật
  ↓
Đã bật GPS → Bắt đầu theo dõi vị trí
```

### 2. Các trường hợp xử lý

#### a. Quyền định vị chưa được cấp
- Hiển thị dialog `PermissionDialog` với:
  - Icon định vị
  - Giải thích lý do cần quyền
  - Nút "Từ chối" và "Cho phép"
- Khi nhấn "Cho phép": Gọi `Geolocator.requestPermission()`
- Khi nhấn "Từ chối": Hiển thị snackbar thông báo

#### b. Quyền bị từ chối vĩnh viễn
- Hiển thị dialog đặc biệt với nút "Mở cài đặt"
- Dẫn người dùng đến cài đặt app để cấp quyền thủ công

#### c. Dịch vụ định vị (GPS) chưa được bật
- Hiển thị dialog `LocationServiceDialog` với:
  - Icon cảnh báo
  - Hướng dẫn bật GPS
  - Nút "Hủy" và "Bật định vị"
- Khi nhấn "Bật định vị": Mở cài đặt GPS bằng `Geolocator.openLocationSettings()`

### 3. Khi quay lại app

Sử dụng `WidgetsBindingObserver` để lắng nghe lifecycle:
- Khi app resume (quay lại từ background)
- Tự động kiểm tra lại dịch vụ định vị
- Nếu đã bật, tiếp tục theo dõi vị trí

## Cấu trúc code

### Files mới

#### 1. `permission_dialog.dart`
```dart
lib/features/map/presentation/widgets/permission_dialog.dart
```
Widget dialog yêu cầu cấp quyền định vị với:
- UI thân thiện
- Giải thích lý do cần quyền
- Static method `show()` để hiển thị dễ dàng

#### 2. `location_service_dialog.dart`
```dart
lib/features/map/presentation/widgets/location_service_dialog.dart
```
Widget dialog yêu cầu bật dịch vụ định vị với:
- Hướng dẫn người dùng
- Nút trực tiếp mở cài đặt GPS
- Static method `show()` để hiển thị

### Files đã cập nhật

#### `map_page.dart`
Thêm các phương thức:
- `_checkLocationAndInitialize()`: Orchestrator chính
- `_checkAndRequestPermission()`: Kiểm tra và yêu cầu quyền
- `_checkAndRequestLocationService()`: Kiểm tra và yêu cầu bật GPS
- `_showPermissionDeniedMessage()`: Thông báo từ chối quyền
- `_showPermissionDeniedForeverDialog()`: Dialog quyền bị từ chối vĩnh viễn
- `_showLocationServiceDisabledMessage()`: Thông báo GPS tắt
- `didChangeAppLifecycleState()`: Xử lý khi quay lại app

## Sử dụng

### Tự động khi mở app
Không cần làm gì, tính năng tự động chạy khi `MapPage` được khởi tạo.

### Tùy chỉnh Dialog

#### Permission Dialog
```dart
await PermissionDialog.show(
  context,
  onAllowPressed: () {
    // Custom logic khi cho phép
  },
  onCancelPressed: () {
    // Custom logic khi từ chối
  },
);
```

#### Location Service Dialog
```dart
await LocationServiceDialog.show(
  context,
  onCancelPressed: () {
    // Custom logic khi hủy
  },
);
```

## Xử lý lỗi

### Lỗi khi kiểm tra quyền
```dart
try {
  final permission = await Geolocator.checkPermission();
} catch (e) {
  // Hiển thị snackbar lỗi
}
```

### Lỗi khi lấy vị trí
```dart
try {
  final location = await ref.read(currentLocationProvider.future);
} catch (e) {
  // Hiển thị snackbar lỗi
}
```

## Best Practices

1. **Không dismiss được dialog**: Sử dụng `barrierDismissible: false` để ép người dùng chọn
2. **Kiểm tra mounted**: Luôn kiểm tra `mounted` trước khi hiển thị UI
3. **Lifecycle observer**: Cleanup trong `dispose()`
4. **User experience**: Giải thích rõ ràng lý do cần quyền

## Testing

### Test quyền
1. Từ chối quyền lần đầu
2. Chấp nhận quyền
3. Từ chối vĩnh viễn (2 lần)

### Test GPS
1. Tắt GPS trước khi mở app
2. Bật GPS từ cài đặt
3. Quay lại app và kiểm tra

### Test lifecycle
1. Mở app → minimize → mở lại
2. Kiểm tra vị trí có tiếp tục update không

## Dependencies

- `geolocator`: ^10.1.0 (hoặc phiên bản tương thích)
- `flutter_riverpod`: Quản lý state
- `flutter/material.dart`: UI components

## Platform-specific

### Android
Cần permissions trong `AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### iOS
Cần keys trong `Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Ứng dụng cần truy cập vị trí để hiển thị bản đồ và tốc độ</string>
```

## Troubleshooting

### Dialog không hiển thị
- Kiểm tra `mounted` status
- Đảm bảo `BuildContext` còn hợp lệ

### GPS không mở được cài đặt
- Kiểm tra `Geolocator.openLocationSettings()` có được support không
- Thử `Geolocator.openAppSettings()` thay thế

### Vị trí không update sau khi cấp quyền
- Kiểm tra `watchLocationProvider` stream
- Verify permission status bằng `Geolocator.checkPermission()`
