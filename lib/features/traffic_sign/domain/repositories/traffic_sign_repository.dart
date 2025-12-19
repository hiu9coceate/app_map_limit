import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';

/// Abstract repository for handling traffic sign recognition data.
/// This defines the contract that the data layer must implement.
abstract class TrafficSignRepository {
  /// Processes the raw output from the machine learning model.
  Future<List<Recognition>> processRecognitions(
      List<Map<String, dynamic>> rawRecognitions);
}
