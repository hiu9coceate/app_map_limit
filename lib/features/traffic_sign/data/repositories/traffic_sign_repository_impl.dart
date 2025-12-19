import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_map_limit/features/traffic_sign/data/datasources/onnx_datasource.dart';
import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';
import 'package:app_map_limit/features/traffic_sign/domain/repositories/traffic_sign_repository.dart';

/// Implementation of the TrafficSignRepository.
/// This class acts as a bridge between the domain layer (use cases) and the data layer (datasources).
class TrafficSignRepositoryImpl implements TrafficSignRepository {
  final OnnxDataSource _onnxDataSource;

  TrafficSignRepositoryImpl(this._onnxDataSource);

  @override
  Future<List<Recognition>> processRecognitions(
      List<Map<String, dynamic>> rawRecognitions) {
    // Here, you would convert the raw map from the model into a list of Recognition objects.
    // This logic depends heavily on the exact output structure of your ONNX model.
    // For now, we'll just pass it through, assuming the datasource handles it.
    return _onnxDataSource.processOutput(rawRecognitions);
  }
}

/// Provider for the TrafficSignRepository.
/// It depends on the onnxDataSourceProvider.
final trafficSignRepositoryProvider = Provider<TrafficSignRepository>((ref) {
  final onnxDataSource = ref.watch(onnxDataSourceProvider);
  return TrafficSignRepositoryImpl(onnxDataSource);
});
