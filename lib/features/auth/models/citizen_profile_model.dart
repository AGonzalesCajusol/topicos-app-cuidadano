import '../../../core/errors/json_contract_exception.dart';

class CitizenProfileModel {
  const CitizenProfileModel({
    required this.id,
    required this.dni,
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  final int id;
  final String dni;
  final String firstName;
  final String lastName;
  final String email;

  String get fullName => '$firstName $lastName'.trim();

  factory CitizenProfileModel.fromJson(Map<String, dynamic> json) {
    return CitizenProfileModel(
      id: jsonInt(json['id'], 'id'),
      dni: jsonString(json['dni'], 'dni'),
      firstName: jsonString(json['first_name'], 'first_name'),
      lastName: jsonString(json['last_name'], 'last_name'),
      email: jsonString(json['email'], 'email'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'dni': dni,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
      };
}
