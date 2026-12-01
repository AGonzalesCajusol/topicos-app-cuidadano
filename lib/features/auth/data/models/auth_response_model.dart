import '../../../../core/network/api_exception.dart';
import 'citizen_model.dart';

class AuthResponseModel {
  const AuthResponseModel._({
    required this.success,
    required this.message,
    required this.tokenType,
    required this.accessToken,
    required this.citizen,
  });

  final bool success;
  final String message;
  final String tokenType;
  final String accessToken;
  final CitizenModel citizen;

  factory AuthResponseModel.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw _invalidResponse();
    }

    final message = json['message'];
    final tokenType = json['token_type'];
    final accessToken = json['access_token'];

    if (json['success'] != true) {
      throw _invalidResponse();
    }

    if (message is! String || message.trim().isEmpty) {
      throw _invalidResponse();
    }

    if (tokenType != 'Bearer') {
      throw _invalidResponse();
    }

    if (accessToken is! String ||
        accessToken.trim().isEmpty ||
        RegExp(r'\s').hasMatch(accessToken)) {
      throw _invalidResponse();
    }

    return AuthResponseModel._(
      success: true,
      message: message,
      tokenType: 'Bearer',
      accessToken: accessToken,
      citizen: CitizenModel.fromJson(json['citizen']),
    );
  }

  static ApiException _invalidResponse() {
    return const ApiException(
      type: ApiErrorType.invalidResponse,
      message: 'La respuesta de autenticación no es válida.',
    );
  }
}
