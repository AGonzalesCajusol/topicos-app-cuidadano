class CitizenLocation {
  const CitizenLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  static const double maximumAccuracy = 50;

  final double latitude;
  final double longitude;
  final double accuracy;

  bool get hasValidCoordinates =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  bool get hasValidAccuracy => accuracy.isFinite && accuracy > 0;

  bool get hasAcceptableAccuracy =>
      hasValidAccuracy && accuracy <= maximumAccuracy;

  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'accuracy': accuracy,
  };
}
