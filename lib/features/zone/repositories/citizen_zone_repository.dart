import '../../../core/errors/api_exception.dart';
import '../../../core/errors/json_contract_exception.dart';
import '../../../core/location/citizen_location_service.dart';
import '../../../core/network/citizen_api_client.dart';
import '../models/citizen_zone_model.dart';

abstract interface class CitizenZoneRepository {
  Future<CitizenZoneSnapshot?> getCurrentZone();
  Future<CitizenZoneSnapshot?> detectZone(CitizenLocation location);
  Future<CitizenZoneSnapshot> confirmZone(CitizenLocation location);
}

class CitizenZoneRepositoryImpl implements CitizenZoneRepository {
  const CitizenZoneRepositoryImpl(this.apiClient);

  final CitizenApiClient apiClient;

  @override
  Future<CitizenZoneSnapshot?> getCurrentZone() async {
    try {
      final response = await apiClient.get('/zonas/actual');
      return CitizenZoneSnapshot.fromCurrentJson(jsonObject(response.raw['data'], 'data'));
    } on NotFoundException {
      return null;
    }
  }

  @override
  Future<CitizenZoneSnapshot?> detectZone(CitizenLocation location) async {
    try {
      final response = await apiClient.post('/zonas/detectar', body: location.toJson());
      return CitizenZoneSnapshot.fromDetectionJson(jsonObject(response.raw['data'], 'data'));
    } on NotFoundException {
      return null;
    }
  }

  @override
  Future<CitizenZoneSnapshot> confirmZone(CitizenLocation location) async {
    final response = await apiClient.post('/zonas/confirmar', body: {...location.toJson(), 'confirmed': true});
    return CitizenZoneSnapshot.fromConfirmationJson(jsonObject(response.raw['data'], 'data'));
  }
}
