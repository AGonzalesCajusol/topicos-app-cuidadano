import '../../../programming/data/models/programming_models.dart';

class CitizenRatingModel {
  const CitizenRatingModel._({
    required this.id,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  final int id;
  final int stars;
  final String? comment;
  final DateTime createdAt;

  factory CitizenRatingModel.fromJson(Object? value) {
    if (value is! Map<String, dynamic>) {
      invalidProgrammingResponse();
    }

    final id = value['id'];
    final stars = value['stars'];
    final comment = value['comment'];
    final timestamp = value['created_at'];

    if (id is! int ||
        id <= 0 ||
        stars is! int ||
        stars < 1 ||
        stars > 5 ||
        !value.containsKey('comment') ||
        (comment != null &&
            (comment is! String || comment.runes.length > 500)) ||
        timestamp is! String ||
        !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(timestamp)) {
      invalidProgrammingResponse();
    }

    final createdAt = DateTime.tryParse(timestamp);

    if (createdAt == null) {
      invalidProgrammingResponse();
    }

    return CitizenRatingModel._(
      id: id,
      stars: stars,
      comment: comment as String?,
      createdAt: createdAt,
    );
  }
}

class RatingModel {
  const RatingModel._({
    required this.programming,
    required this.canRate,
    required this.rating,
  });

  final ProgrammingModel programming;
  final bool canRate;
  final CitizenRatingModel? rating;

  bool get alreadyRated => rating != null;

  int get programmingId => programming.id;

  int get zoneId => programming.zoneId;

  factory RatingModel.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['success'] != true ||
        value['timezone'] != 'America/Lima') {
      invalidProgrammingResponse();
    }

    final data = value['data'];

    if (data is! Map<String, dynamic>) {
      invalidProgrammingResponse();
    }

    final programming = ProgrammingModel.fromJson({
      ...data,
      'id': data['programming_id'],
    });

    final canRate = data['can_rate'];
    final alreadyRated = data['already_rated'];

    if (canRate is! bool ||
        alreadyRated is! bool ||
        !data.containsKey('rating')) {
      invalidProgrammingResponse();
    }

    final rating = data['rating'] == null
        ? null
        : CitizenRatingModel.fromJson(data['rating']);

    if (alreadyRated != (rating != null) ||
        canRate != (programming.isFinished && rating == null)) {
      invalidProgrammingResponse();
    }

    return RatingModel._(
      programming: programming,
      canRate: canRate,
      rating: rating,
    );
  }
}
