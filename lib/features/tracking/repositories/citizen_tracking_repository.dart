import '../../../core/network/citizen_api_client.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../models/citizen_tracking_model.dart';

abstract interface class CitizenTrackingRepository {
  Future<CitizenTrackingModel> getLatest(int programmingId);
}

class CitizenTrackingRepositoryImpl implements CitizenTrackingRepository {
  const CitizenTrackingRepositoryImpl(this.apiClient);

  final CitizenApiClient apiClient;

  @override
  Future<CitizenTrackingModel> getLatest(int programmingId) async {
    final response = await apiClient.get('/programaciones/$programmingId/ubicacion');
    return CitizenTrackingModel.fromJson(jsonObject(response.raw['data'], 'data'));
  }
}
