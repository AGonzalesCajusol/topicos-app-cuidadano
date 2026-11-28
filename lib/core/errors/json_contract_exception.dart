import 'api_exception.dart';

class JsonContractException extends ApiException {
  const JsonContractException(String message, {super.responseBody}) : super(message: message);
}

Map<String, dynamic> jsonObject(Object? value, String path) {
  if (value is Map) return Map<String, dynamic>.from(value);
  throw JsonContractException('La respuesta contiene un objeto inválido en $path.');
}

String jsonString(Object? value, String path) {
  if (value is String) return value;
  throw JsonContractException('La respuesta contiene un texto inválido en $path.');
}

String? jsonNullableString(Object? value, String path) {
  if (value == null) return null;
  return jsonString(value, path);
}

int jsonInt(Object? value, String path) {
  if (value is num) return value.toInt();
  throw JsonContractException('La respuesta contiene un entero inválido en $path.');
}

int? jsonNullableInt(Object? value, String path) {
  if (value == null) return null;
  return jsonInt(value, path);
}

double jsonDouble(Object? value, String path) {
  if (value is num) return value.toDouble();
  throw JsonContractException('La respuesta contiene un número inválido en $path.');
}

double? jsonNullableDouble(Object? value, String path) {
  if (value == null) return null;
  return jsonDouble(value, path);
}

bool jsonBool(Object? value, String path) {
  if (value is bool) return value;
  throw JsonContractException('La respuesta contiene un booleano inválido en $path.');
}

bool? jsonNullableBool(Object? value, String path) {
  if (value == null) return null;
  return jsonBool(value, path);
}

DateTime? jsonNullableDate(Object? value, String path) {
  if (value == null) return null;
  final text = jsonString(value, path);
  final parsed = DateTime.tryParse(text);
  if (parsed == null) throw JsonContractException('La respuesta contiene una fecha inválida en $path.');
  return parsed;
}
