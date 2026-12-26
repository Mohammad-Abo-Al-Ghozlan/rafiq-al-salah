class Place {
  const Place({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.timeZone,
    this.isDeviceLocation = false,
  });

  final String name;
  final double latitude;
  final double longitude;

  /// IANA identifier, for example `Asia/Beirut`.
  final String timeZone;
  final bool isDeviceLocation;

  static Place? tryParse(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    final timeZone = json['timeZone'];
    if (name is! String ||
        latitude is! num ||
        longitude is! num ||
        timeZone is! String) {
      return null;
    }
    return Place(
      name: name,
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      timeZone: timeZone,
      isDeviceLocation: json['isDeviceLocation'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'timeZone': timeZone,
    'isDeviceLocation': isDeviceLocation,
  };

  @override
  bool operator ==(Object other) =>
      other is Place &&
      other.name == name &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.timeZone == timeZone &&
      other.isDeviceLocation == isDeviceLocation;

  @override
  int get hashCode =>
      Object.hash(name, latitude, longitude, timeZone, isDeviceLocation);
}
