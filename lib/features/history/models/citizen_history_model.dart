import '../../../core/errors/json_contract_exception.dart';

class CitizenHistoryModel {
  const CitizenHistoryModel({required this.id, required this.date, required this.zone, required this.shift, required this.vehicle, required this.status, required this.startedAt, required this.finishedAt});

  final int id;
  final DateTime? date;
  final CitizenHistoryZone zone;
  final CitizenHistoryShift shift;
  final CitizenHistoryVehicle vehicle;
  final String status;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  factory CitizenHistoryModel.fromJson(Map<String, dynamic> json) => CitizenHistoryModel(
        id: jsonInt(json['id'], 'id'),
        date: jsonNullableDate(json['date'], 'date'),
        zone: CitizenHistoryZone.fromJson(jsonObject(json['zone'], 'zone')),
        shift: CitizenHistoryShift.fromJson(jsonObject(json['shift'], 'shift')),
        vehicle: CitizenHistoryVehicle.fromJson(jsonObject(json['vehicle'], 'vehicle')),
        status: jsonString(json['status'], 'status'),
        startedAt: jsonNullableDate(json['started_at'], 'started_at'),
        finishedAt: jsonNullableDate(json['finished_at'], 'finished_at'),
      );
}

class CitizenHistoryZone {
  const CitizenHistoryZone({required this.id, required this.name});

  final int? id;
  final String? name;

  factory CitizenHistoryZone.fromJson(Map<String, dynamic> json) => CitizenHistoryZone(id: jsonNullableInt(json['id'], 'zone.id'), name: jsonNullableString(json['name'], 'zone.name'));
}

class CitizenHistoryShift {
  const CitizenHistoryShift({required this.id, required this.name, required this.schedule});

  final int? id;
  final String? name;
  final CitizenHistorySchedule schedule;

  factory CitizenHistoryShift.fromJson(Map<String, dynamic> json) => CitizenHistoryShift(
        id: jsonNullableInt(json['id'], 'shift.id'),
        name: jsonNullableString(json['name'], 'shift.name'),
        schedule: CitizenHistorySchedule.fromJson(jsonObject(json['schedule'], 'shift.schedule')),
      );
}

class CitizenHistorySchedule {
  const CitizenHistorySchedule({required this.start, required this.end});

  final String start;
  final String end;

  factory CitizenHistorySchedule.fromJson(Map<String, dynamic> json) => CitizenHistorySchedule(start: json['start'] == null ? '' : jsonString(json['start'], 'schedule.start'), end: json['end'] == null ? '' : jsonString(json['end'], 'schedule.end'));
}

class CitizenHistoryVehicle {
  const CitizenHistoryVehicle({required this.id, required this.name, required this.plate});

  final int? id;
  final String? name;
  final String? plate;

  factory CitizenHistoryVehicle.fromJson(Map<String, dynamic> json) => CitizenHistoryVehicle(id: jsonNullableInt(json['id'], 'vehicle.id'), name: jsonNullableString(json['name'], 'vehicle.name'), plate: jsonNullableString(json['plate'], 'vehicle.plate'));
}
