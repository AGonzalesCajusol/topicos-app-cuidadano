import '../../../core/errors/json_contract_exception.dart';

class CitizenProgrammingModel {
  const CitizenProgrammingModel({required this.id, required this.date, required this.zone, required this.shift, required this.status, required this.vehicle});

  final int id;
  final DateTime? date;
  final CitizenProgrammingZone zone;
  final CitizenProgrammingShift shift;
  final String status;
  final CitizenProgrammingVehicle vehicle;

  factory CitizenProgrammingModel.fromJson(Map<String, dynamic> json) => CitizenProgrammingModel(
        id: jsonInt(json['id'], 'id'),
        date: jsonNullableDate(json['date'], 'date'),
        zone: CitizenProgrammingZone.fromJson(jsonObject(json['zone'], 'zone')),
        shift: CitizenProgrammingShift.fromJson(jsonObject(json['shift'], 'shift')),
        status: jsonString(json['status'], 'status'),
        vehicle: CitizenProgrammingVehicle.fromJson(jsonObject(json['vehicle'], 'vehicle')),
      );
}

class CitizenProgrammingZone {
  const CitizenProgrammingZone({required this.id, required this.name});

  final int id;
  final String name;

  factory CitizenProgrammingZone.fromJson(Map<String, dynamic> json) => CitizenProgrammingZone(id: jsonInt(json['id'], 'zone.id'), name: jsonString(json['name'], 'zone.name'));
}

class CitizenProgrammingShift {
  const CitizenProgrammingShift({required this.id, required this.name, required this.schedule});

  final int id;
  final String name;
  final CitizenProgrammingSchedule schedule;

  factory CitizenProgrammingShift.fromJson(Map<String, dynamic> json) => CitizenProgrammingShift(
        id: jsonInt(json['id'], 'shift.id'),
        name: jsonString(json['name'], 'shift.name'),
        schedule: CitizenProgrammingSchedule.fromJson(jsonObject(json['schedule'], 'shift.schedule')),
      );
}

class CitizenProgrammingSchedule {
  const CitizenProgrammingSchedule({required this.start, required this.end});

  final String start;
  final String end;

  factory CitizenProgrammingSchedule.fromJson(Map<String, dynamic> json) => CitizenProgrammingSchedule(start: jsonString(json['start'], 'schedule.start'), end: jsonString(json['end'], 'schedule.end'));
}

class CitizenProgrammingVehicle {
  const CitizenProgrammingVehicle({required this.id, required this.name, required this.code, required this.plate});

  final int id;
  final String name;
  final String code;
  final String plate;

  factory CitizenProgrammingVehicle.fromJson(Map<String, dynamic> json) => CitizenProgrammingVehicle(
        id: jsonInt(json['id'], 'vehicle.id'),
        name: jsonString(json['name'], 'vehicle.name'),
        code: jsonString(json['code'], 'vehicle.code'),
        plate: jsonString(json['plate'], 'vehicle.plate'),
      );
}
