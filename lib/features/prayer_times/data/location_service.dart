import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/place.dart';
import 'cities.dart';

enum LocationFailure { serviceDisabled, denied, deniedForever, unavailable }

class LocationException implements Exception {
  const LocationException(this.reason);
  final LocationFailure reason;
}

class LocationService {
  static const double _cityRadiusMeters = 30000;
  static const double _movedMeters = 25000;

  /// Asks for permission if needed. Throws [LocationException].
  Future<Place> detect() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationFailure.serviceDisabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationFailure.deniedForever);
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(LocationFailure.denied);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return await _toPlace(position);
    } on Exception {
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) {
        throw const LocationException(LocationFailure.unavailable);
      }
      return _toPlace(last);
    }
  }

  /// Returns an updated place when the phone moved or its time zone changed.
  /// Never prompts the user and never throws.
  Future<Place?> refresh(Place current) async {
    if (!current.isDeviceLocation) return null;
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null &&
            Geolocator.distanceBetween(
                  current.latitude,
                  current.longitude,
                  last.latitude,
                  last.longitude,
                ) >
                _movedMeters) {
          return await _toPlace(last);
        }
      }
      final zone = await _deviceTimeZone();
      if (zone == current.timeZone) return null;
      return Place(
        name: current.name,
        latitude: current.latitude,
        longitude: current.longitude,
        timeZone: zone,
        isDeviceLocation: true,
      );
    } on Exception {
      return null;
    }
  }

  Future<Place> _toPlace(Position position) async {
    var name = 'موقعي الحالي';
    var nearest = _cityRadiusMeters;
    for (final city in cities) {
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        city.latitude,
        city.longitude,
      );
      if (distance < nearest) {
        nearest = distance;
        name = city.name;
      }
    }
    return Place(
      name: name,
      latitude: position.latitude,
      longitude: position.longitude,
      timeZone: await _deviceTimeZone(),
      isDeviceLocation: true,
    );
  }

  Future<String> _deviceTimeZone() async {
    final info = await FlutterTimezone.getLocalTimezone();
    try {
      tz.getLocation(info.identifier);
    } on tz.LocationNotFoundException {
      throw const LocationException(LocationFailure.unavailable);
    }
    return info.identifier;
  }
}
