import '../../../core/errors/json_contract_exception.dart';

class CitizenRatingModel {
  const CitizenRatingModel({required this.id, required this.programming, required this.stars, required this.comment, required this.createdAt});

  final int id;
  final CitizenRatedProgramming programming;
  final int stars;
  final String? comment;
  final DateTime? createdAt;

  factory CitizenRatingModel.fromJson(Map<String, dynamic> json) => CitizenRatingModel(
        id: jsonInt(json['id'], 'id'),
        programming: CitizenRatedProgramming.fromJson(jsonObject(json['programming'], 'programming')),
        stars: jsonInt(json['stars'], 'stars'),
        comment: jsonNullableString(json['comment'], 'comment'),
        createdAt: jsonNullableDate(json['created_at'], 'created_at'),
      );
}

class CitizenRatedProgramming {
  const CitizenRatedProgramming({required this.id, required this.date, required this.zone, required this.shift, required this.vehicle});

  final int? id;
  final DateTime? date;
  final CitizenRatedZone zone;
  final CitizenRatedShift shift;
  final CitizenRatedVehicle vehicle;

  factory CitizenRatedProgramming.fromJson(Map<String, dynamic> json) => CitizenRatedProgramming(
        id: jsonNullableInt(json['id'], 'programming.id'),
        date: jsonNullableDate(json['date'], 'programming.date'),
        zone: CitizenRatedZone.fromJson(jsonObject(json['zone'], 'programming.zone')),
        shift: CitizenRatedShift.fromJson(jsonObject(json['shift'], 'programming.shift')),
        vehicle: CitizenRatedVehicle.fromJson(jsonObject(json['vehicle'], 'programming.vehicle')),
      );
}

class CitizenRatedZone {
  const CitizenRatedZone({required this.id, required this.name});

  final int? id;
  final String? name;

  factory CitizenRatedZone.fromJson(Map<String, dynamic> json) => CitizenRatedZone(id: jsonNullableInt(json['id'], 'zone.id'), name: jsonNullableString(json['name'], 'zone.name'));
}

class CitizenRatedShift {
  const CitizenRatedShift({required this.id, required this.name, required this.schedule});

  final int? id;
  final String? name;
  final CitizenRatedSchedule schedule;

  factory CitizenRatedShift.fromJson(Map<String, dynamic> json) => CitizenRatedShift(
        id: jsonNullableInt(json['id'], 'shift.id'),
        name: jsonNullableString(json['name'], 'shift.name'),
        schedule: CitizenRatedSchedule.fromJson(jsonObject(json['schedule'], 'shift.schedule')),
      );
}

class CitizenRatedSchedule {
  const CitizenRatedSchedule({required this.start, required this.end});

  final String start;
  final String end;

  factory CitizenRatedSchedule.fromJson(Map<String, dynamic> json) => CitizenRatedSchedule(start: json['start'] == null ? '' : jsonString(json['start'], 'schedule.start'), end: json['end'] == null ? '' : jsonString(json['end'], 'schedule.end'));
}

class CitizenRatedVehicle {
  const CitizenRatedVehicle({required this.id, required this.name, required this.plate});

  final int? id;
  final String? name;
  final String? plate;

  factory CitizenRatedVehicle.fromJson(Map<String, dynamic> json) => CitizenRatedVehicle(id: jsonNullableInt(json['id'], 'vehicle.id'), name: jsonNullableString(json['name'], 'vehicle.name'), plate: jsonNullableString(json['plate'], 'vehicle.plate'));
}
