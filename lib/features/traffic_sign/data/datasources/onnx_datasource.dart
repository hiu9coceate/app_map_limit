import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';
import 'package:onnxruntime/onnxruntime.dart';
import 'package:image/image.dart' as img;

/// Abstract class for the ONNX data source.
/// This defines the contract for interacting with the ONNX model.
abstract class OnnxDataSource {
  Future<List<Recognition>> processOutput(List<Map<String, dynamic>> rawOutput);
  Future<List<Map<String, dynamic>>> runModel(img.Image image);
}

/// Implementation of the OnnxDataSource.
/// This class handles the loading and execution of the ONNX model.
class OnnxDataSourceImpl implements OnnxDataSource {
  OrtSession? _session;

  OnnxDataSourceImpl() {
    _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      final modelPath = 'assets/models/yolov8n.onnx';
      final modelData = await rootBundle.load(modelPath);
      final bytes = modelData.buffer.asUint8List();
      final options = OrtSessionOptions();
      _session = OrtSession.fromBuffer(bytes, options);
    } catch (e) {
      print("Error loading model: $e");
    }
  }

  @override
  Future<List<Map<String, dynamic>>> runModel(img.Image image) async {
    if (_session == null) {
      await _loadModel();
      if (_session == null) {
        return [];
      }
    }

    // Preprocess the image to fit the model input requirements
    // This is a placeholder and needs to be adapted to your specific model
    final input = _preprocess(image);

    final runOptions = OrtRunOptions();
    final inputOrt = OrtValueTensor.createTensorWithDataList(input);
    final inputs = {'images': inputOrt};
    final outputs = await _session!.runAsync(runOptions, inputs);
    inputOrt.release();

    // Post-process the output to a more usable format
    final processedOutput = _postprocess(outputs ?? []);

    return processedOutput;
  }

  @override
  Future<List<Recognition>> processOutput(
      List<Map<String, dynamic>> rawOutput) async {
    // Convert the raw output from the model into a list of Recognition objects
    // This logic is highly dependent on your model's output format
    // The following is a placeholder
    final recognitions = rawOutput.map((e) {
      return Recognition(
        location: e['location'], // Assuming 'location' is a Rect
        label: e['label'],
        score: e['score'],
      );
    }).toList();

    return recognitions;
  }

  /// Prepares the image for the model.
  List<List<List<List<double>>>> _preprocess(img.Image image) {
    // Placeholder for preprocessing logic.
    // This should normalize and reshape the image data as required by your model.
    // Example: Convert image to a float tensor
    return [
      [
        [
          [1.0]
        ]
      ]
    ];
  }

  /// Processes the model's output.
  List<Map<String, dynamic>> _postprocess(List<OrtValue?> outputs) {
    // Placeholder for post-processing logic.
    // This should interpret the model's output tensor and convert it into
    // a list of maps, where each map represents a detected object.
    return [];
  }
}

/// Provider for the OnnxDataSource.
final onnxDataSourceProvider = Provider<OnnxDataSource>((ref) {
  return OnnxDataSourceImpl();
});
