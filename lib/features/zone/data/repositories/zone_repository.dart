import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_client.dart';

import '../models/citizen_location.dart';
import '../models/zone_models.dart';

abstract interface class ZoneRepository {
  Future<List<ZoneModel>> availableZones({required String token});

  Future<CurrentZoneModel> currentZone({required String token});

  Future<ZoneDetectionModel> detectZone({
    required String token,
    required CitizenLocation location,
  });

  Future<ZoneConfirmationModel> confirmZone({
    required String token,
    required int zoneId,
    required int? expectedZoneId,
    required CitizenLocation location,
  });

  Future<ZoneConfirmationModel> assignZoneManually({
    required String token,
    required int zoneId,
    required int? expectedZoneId,
  });
}

class LaravelZoneRepository implements ZoneRepository {
  LaravelZoneRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<ZoneModel>> availableZones({required String token}) async {
    final json = await _apiClient.get(ApiConfig.zones, token: token);

    requireZoneSuccess(json);

    final rawZones = json['zones'];

    if (rawZones is! List) {
      invalidZoneResponse();
    }

    final zones = rawZones.map(ZoneModel.fromJson).toList();

    if (zones.any((zone) => !zone.hasPerimeter)) {
      invalidZoneResponse();
    }

    return List.unmodifiable(zones);
  }

  @override
  Future<CurrentZoneModel> currentZone({required String token}) async {
    final json = await _apiClient.get(ApiConfig.currentZone, token: token);

    return CurrentZoneModel.fromJson(json);
  }

  @override
  Future<ZoneDetectionModel> detectZone({
    required String token,
    required CitizenLocation location,
  }) async {
    final json = await _apiClient.post(
      ApiConfig.detectZone,
      token: token,
      body: location.toJson(),
    );

    return ZoneDetectionModel.fromJson(json);
  }

  @override
  Future<ZoneConfirmationModel> confirmZone({
    required String token,
    required int zoneId,
    required int? expectedZoneId,
    required CitizenLocation location,
  }) async {
    final json = await _apiClient.post(
      ApiConfig.confirmZone,
      token: token,
      body: {
        ...location.toJson(),
        'zone_id': zoneId,
        'expected_zone_id': expectedZoneId,
      },
    );

    final result = ZoneConfirmationModel.fromJson(json);

    if (result.zone.id != zoneId) {
      invalidZoneResponse();
    }

    return result;
  }

  @override
  Future<ZoneConfirmationModel> assignZoneManually({
    required String token,
    required int zoneId,
    required int? expectedZoneId,
  }) async {
    final json = await _apiClient.post(
      ApiConfig.assignManualZone,
      token: token,
      body: {'zone_id': zoneId, 'expected_zone_id': expectedZoneId},
    );

    final result = ZoneConfirmationModel.fromJson(json);

    if (result.zone.id != zoneId ||
        (result.status != ZoneConfirmationStatus.unchanged &&
            (!result.assignment.isManual ||
                result.assignment.location != null))) {
      invalidZoneResponse();
    }

    return result;
  }
}
