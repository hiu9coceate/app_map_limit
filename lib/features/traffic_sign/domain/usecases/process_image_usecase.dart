import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_map_limit/features/traffic_sign/domain/entities/recognition.dart';
import 'package:app_map_limit/features/traffic_sign/domain/repositories/traffic_sign_repository.dart';
import 'package:app_map_limit/features/traffic_sign/data/repositories/traffic_sign_repository_impl.dart';

/// Use case for processing raw model output into a structured list of recognitions.
class ProcessImageUseCase {
  final TrafficSignRepository _repository;

  ProcessImageUseCase(this._repository);

  /// Takes the raw output from the model and delegates processing to the repository.
  Future<List<Recognition>> call(
      List<Map<String, dynamic>> rawRecognitions) async {
    return _repository.processRecognitions(rawRecognitions);
  }
}

/// Provider for the ProcessImageUseCase.
/// It depends on the trafficSignRepositoryProvider.
final processImageUseCaseProvider = Provider<ProcessImageUseCase>((ref) {
  final repository = ref.watch(trafficSignRepositoryProvider);
  return ProcessImageUseCase(repository);
});
