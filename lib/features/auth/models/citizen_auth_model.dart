import 'citizen_profile_model.dart';
import '../../../core/errors/json_contract_exception.dart';

class CitizenAuthModel {
  const CitizenAuthModel({required this.accessToken, required this.tokenType, required this.citizen});

  final String accessToken;
  final String tokenType;
  final CitizenProfileModel citizen;

  factory CitizenAuthModel.fromJson(Map<String, dynamic> json) {
    return CitizenAuthModel(
      accessToken: jsonString(json['access_token'], 'access_token'),
      tokenType: json['token_type'] == null ? 'Bearer' : jsonString(json['token_type'], 'token_type'),
      citizen: CitizenProfileModel.fromJson(jsonObject(json['citizen'], 'citizen')),
    );
  }
}
