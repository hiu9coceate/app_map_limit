# 📸 Image Quality Filter - Tóm tắt các thay đổi

## 🎯 Mục đích
Thêm phần **lọc ảnh mờ** vào quy trình xử lý realtime. Chỉ xử lý ảnh **rõ nhất** để tăng độ chính xác detection.

---

## 🔧 Các thay đổi chính

### 1️⃣ File: `onnx_detector_service.dart`

#### Thêm các hằng số và biến mới:
```dart
// Lưu thông tin ảnh tốt nhất hiện tại
double _bestImageQuality = 0.0;
img.Image? _bestImage;
DetectionResult? _bestDetection;
int _bestImageFrameCount = 0;

// Ngưỡng độ mờ (Laplacian variance)
static const double blurThreshold = 100.0;           // Ảnh rõ khi variance > 100
static const double minImageQualityScore = 50.0;    // Min quality để chấp nhận
```

#### Thêm 4 hàm mới:

**1. `_calculateImageQuality(img.Image)` - Tính độ mờ của ảnh**
- Dùng **Laplacian Filter** để phát hiện edge
- Tính **variance** của Laplacian
- Giá trị cao = ảnh rõ, giá trị thấp = ảnh mờ
- Threshold: ~100 = ảnh rõ, <50 = ảnh mờ

**2. `_isImageClear(double)` - Kiểm tra ảnh có đủ rõ**
- So sánh quality score với threshold
- In log kết quả

**3. `_isBetterImage(double, DetectionResult?)` - So sánh ảnh hiện tại với ảnh tốt nhất**
- Dùng công thức kết hợp:
  - 60% dựa trên **độ rõ** (quality)
  - 40% dựa trên **confidence** của detection
- Return `true` nếu ảnh hiện tại tốt hơn

**4. `_resetBestImage()` - Reset ảnh tốt nhất**
- Reset sau khi đã sử dụng lâu (30 frames)

#### Sửa hàm `detectFromImageData()`:

**Trước:**
- Chỉ chọn detection có confidence cao nhất
- Không kiểm tra độ rõ

**Sau:**
- 🔍 **Bước 1**: Kiểm tra độ mờ
  - Nếu ảnh mờ → bỏ qua, trả về ảnh tốt nhất trước đó (nếu có)
  - Nếu ảnh rõ → tiếp tục xử lý

- 🏆 **Bước 2**: So sánh với ảnh tốt nhất
  - Nếu ảnh hiện tại tốt hơn → cập nhật ảnh tốt nhất
  - Nếu không tốt hơn nhưng vẫn rõ → sử dụng ảnh hiện tại
  - Nếu có ảnh tốt nhất → tiếp tục sử dụng (reset sau 30 frames)

---

### 2️⃣ File: `traffic_sign_provider.dart`

#### Sửa `TrafficSignRecognitionNotifier`:
- Remove parameter `ProcessImageUseCase` (không sử dụng)
- Remove import `process_image_usecase` (unused)
- Thêm comment về lọc ảnh mờ

#### Cấu trúc xử lý realtime:
```
Camera Stream (30fps)
    ↓
Skip frames (1/8) = 3.75fps
    ↓
Convert YUV420 → RGB → Rotate
    ↓
Detectfrom ImageData (với kiểm tra blur)
    ↓
Convert → Recognition
    ↓
Display Result
```

---

## 📊 Logic xử lý chi tiết

### Quality Score Calculation:
```
quality = variance(Laplacian_filter(image))

Nếu quality > 100  → ✅ Ảnh rõ
Nếu 50 < quality ≤ 100 → ⚠️ Ảnh trung bình
Nếu quality ≤ 50   → ❌ Ảnh mờ
```

### Best Image Selection:
```
score = (quality / 200) × 0.6 + confidence × 0.4
         └─ độ rõ: 60% ──┬── └─ độ tin cậy: 40%
```

---

## 🎯 Lợi ích

✅ **Tăng độ chính xác** - Chỉ xử lý ảnh rõ  
✅ **Giảm false positive** - Loại bỏ ảnh mờ  
✅ **Ổn định output** - Giữ lại ảnh tốt nhất  
✅ **Tiết kiệm tài nguyên** - Skip ảnh mờ không cần xử lý  

---

## 🔍 Debug Output

Xem console log:
```
🔍 Image Quality Score: 145.67 - ✅ RÕ
🏆 Cập nhật ảnh tốt nhất! Quality: 145.67, Confidence: 0.950
⚠️ Ảnh hiện tại mờ (quality: 45.23), bỏ qua
✅ Sử dụng ảnh tốt nhất đã lưu (quality: 145.67)
```

---

## 🚀 Cách sử dụng

Code đã tích hợp sẵn. Không cần config thêm.

Nếu muốn điều chỉnh:
```dart
// Thay đổi threshold độ mờ
static const double blurThreshold = 100.0;  // Giảm = lộng lẫy hơn

// Thay đổi % weight cho quality vs confidence
final qualityWeight = 0.6;      // Giảm = ưu tiên confidence hơn
final confidenceWeight = 0.4;   // Tăng = ưu tiên confidence hơn

// Thay đổi lúc reset ảnh tốt nhất
if (_bestImageFrameCount > 30)  // Giảm = reset nhanh hơn
```

---

## 📌 Ngưỡng khác được dùng

| Parameter | Giá trị | Ý nghĩa |
|-----------|--------|---------|
| blurThreshold | 100.0 | Ảnh rõ khi variance > 100 |
| minImageQualityScore | 50.0 | Min để chấp nhận ảnh |
| qualityWeight | 0.6 | 60% dựa vào độ rõ |
| confidenceWeight | 0.4 | 40% dựa vào confidence |
| resetFrameCount | 30 | Reset ảnh tốt nhất sau 30 frames |

---

## ⚠️ Lưu ý

1. **Laplacian filter chạy trên resolution 320x320** để tính nhanh
2. **Variance được normalize** bằng cách chia cho 200 khi tính score
3. **Ảnh tốt nhất được giữ lại 30 frames** để ổn định output
4. **Logic được chạy trên main detection thread** (trong `detectFromImageData`)
