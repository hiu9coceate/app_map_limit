# 🚗 App Map Limit - Real-Time Traffic Sign Detection

[![Flutter](https://img.shields.io/badge/Flutter-3.22.2-blue.svg)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.4.0-0175C2.svg)](https://dart.dev)
[![ONNX Runtime](https://img.shields.io/badge/ONNX%20Runtime-1.4.1-green.svg)](https://onnxruntime.ai)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

> 🎯 Intelligent mobile app for **real-time traffic sign detection**, **speed monitoring**, and **location tracking** using on-device AI inference with ONNX Runtime.

<div align="center">

**[Features](#-features)** • **[Screenshots](#-screenshots)** • **[Quick Start](#-quick-start)** • **[Architecture](#-architecture)** • **[Model Training](#-model-training)** • **[Author](#-author)**

</div>

---

## ✨ Features

### 🗺️ Real-Time Map & Location Tracking
- Live GPS tracking with interactive Flutter Map
- Real-time position markers & speed display
- **Kalman filter** smoothing (~60% noise reduction)
- Location permission handling

### 🚦 AI-Powered Traffic Sign Detection & Classification
- **Dual-Model Architecture:**
  - **YOLOv8-Nano:** Object detection (15 sign types)
  - **MobileNetV2:** Speed limit classification
- **ONNX Runtime** local inference (no cloud API)
- **95%+ validation accuracy** on both models
- Real-time camera + gallery import
- Non-maximum suppression (NMS) for accuracy

### 📊 Advanced Speed Monitoring
- Multi-stage filtering pipeline:
  - **Kalman Filter:** GPS noise reduction
  - **Moving Average:** 5-point window smoothing
  - **Motion Detector:** Realistic speed validation
  - **Exponential Smoother:** UI stability (α=0.3)
- **Speed jitter:** ±15 km/h → ±2 km/h ✅

### 📱 Clean & Responsive UI
- Dark mode support
- Interactive menu system
- Real-time data visualization
- 60 FPS stable rendering

---

## 📸 Screenshots

| Training Results (MobileNetV2) | Real-time Detection | Field Testing |
|:---:|:---:|:---:|
| ![Training](imgKQ/bieudoacc.jpg) | ![Detection](imgKQ/testMB.png) | ![Field](imgKQ/kqtest.png) |
| Speed Limit Classification | Multi-Sign Detection | Live Deployment |

---

## 🤖 Model Training

### Dual-Model Architecture

#### **YOLOv8-Nano: Traffic Sign Detection**
- **Real-time object detection** for all 15 traffic sign types
- Base model: Pre-trained on COCO dataset
- Fine-tuned on Vietnamese traffic sign dataset
- **Input:** [1, 3, 640, 640] RGB
- **Output:** [x, y, w, h, confidence, class_id]
- **Inference:** 200-350ms (Android mid-range)
- **Model Size:** ~25MB

#### **MobileNetV2: Speed Limit Classification**
- **Two-Phase Fine-Tuning Strategy:**

**Phase A: Frozen Backbone (Epochs 0-15)**
- Freeze base model → train classification head only
- Loss: 1.75 → 0.75 | Accuracy: 50% → 68%

**Phase B: Full Fine-Tuning (Epochs 16-35)**  
- Unfreeze all layers → lower learning rate
- Loss: 0.75 → 0.03 | Accuracy: 68% → **99%** ⭐

- **Input:** [1, 3, 224, 224] RGB
- **Output:** Speed limit class (50km/h, 60km/h, 80km/h, etc.)
- **Inference:** 50-100ms
- **Model Size:** ~10MB (ultra-compact)

### Models Overview
| Model | Type | Input | Classes | Inference | Size |
|-------|------|-------|---------|-----------|------|
| **YOLOv8-Nano** | Detection | 640×640 | 15 traffic signs | 200-350ms | ~25MB |
| **MobileNetV2** | Classification | 224×224 | Speed limits | 50-100ms | ~10MB |

### Dataset & Training Details
- **YOLOv8-Nano:** 2,500+ annotated traffic sign images (80/20 split)
- **MobileNetV2:** 1,500+ speed limit sign crops (80/20 split)
- **Augmentation:** Rotation, brightness, contrast, horizontal flip
- **Optimizer:** Adam with learning rate schedule

---

## 🔧 Technical Depth

### Kalman Filter for GPS Smoothing
GPS signals suffer from urban multipath fading. **Kalman Filter** combines noisy measurements with motion models:

$$\hat{x}_{k} = A\hat{x}_{k-1} + Bu_k \quad | \quad K_k = P_k H^T (HP_k H^T + R)^{-1}$$

**Results:**
- ✅ 60% noise reduction
- ✅ <5m accuracy in typical conditions  
- ✅ Stable display (no sudden jumps)

### Speed Calculation Pipeline
```
GPS Data → Kalman Smoothing → Velocity Estimation
            ↓                        ↓
         Moving Average ← Motion Detector
         (5-point window)           ↓
                            Exponential Smoother (α=0.3)
                                     ↓
                            Display Output (km/h)
```

**Performance:** Speed jitter ±15 → ±2 km/h | CPU 5-8% → 3-4% | 60 FPS stable

---

## 🏗️ Architecture

Clean Architecture with **Riverpod** state management & **Dual ONNX Models**:

```
lib/
├── features/
│   ├── map/                    # GPS & Real-time Tracking
│   │   ├── data/               # Geolocator, Repositories
│   │   ├── domain/             # Entities, Use Cases
│   │   ├── services/           # Kalman, Speed Filters
│   │   └── presentation/       # UI (Riverpod providers)
│   ├── traffic_sign/           # AI Detection & Classification
│   │   ├── data/
│   │   │   └── services/       # ONNX Runtime (YOLOv8 + MobileNetV2)
│   │   ├── domain/             # Detection Entities
│   │   └── presentation/       # Detection UI
│   └── menu/                   # Navigation
└── main.dart
```

**AI Pipeline:**
- **YOLOv8-Nano:** Detects sign bounding boxes
- **MobileNetV2:** Classifies speed limit values from detected crops
- **NMS & Filtering:** Post-processing for accuracy

**Tech Stack:**
- Riverpod (state management)
- ONNX Runtime (dual inference)
- Flutter Map v6.1.0
- Geolocator v10.1.0

---

## 🚀 Quick Start

### Prerequisites
- Flutter 3.22.2 (FVM)
- Dart ^3.4.0
- Android minSdk 24 (ONNX requirement)

### Installation
```bash
git clone https://github.com/hiu9coceate/app_map_limit.git
cd app_map_limit

dart pub global activate fvm
fvm use 3.22.2
fvm flutter pub get
fvm flutter run --release
```

### Build Production
```bash
fvm flutter build apk              # Android APK
fvm flutter build appbundle        # Google Play
```

---

## 🔒 Privacy & Performance

✅ **On-Device Processing:** All AI & location data stays local  
✅ **Low Latency:** 200-350ms inference on mid-range devices  
✅ **Offline Support:** Maps & detection work without internet  
✅ **Optimized:** ~40MB ONNX model size

---

## 👤 Author

**Lưu Trọng Hiếu** (Hieu Luu)
- 🎓 IT Student at HUTECH (Ho Chi Minh City University of Technology)
- 🚀 AI Engineering, Edge AI, Robotics
- 📧 Email: **hieu93thcstanduc@gmail.com**
- 🔗 GitHub: **[@hiu9coceate](https://github.com/hiu9coceate)**

---

## 🙏 Acknowledgments

- **Flutter Team** - Cross-platform framework excellence
- **ONNX Runtime Team** - Powerful mobile inference engine
- **HUTECH University** - Academic support & competitions
- **Community** - Open source feedback & contributions

---


<div align="center">

**Made with ❤️ by Lưu Trọng Hiếu**

⭐ If helpful, please star this repository!

</div>
