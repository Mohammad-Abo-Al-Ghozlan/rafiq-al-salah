import '../domain/place.dart';

/// Offline fallback for users who do not share their location.
const List<Place> cities = [
  Place(name: 'بيروت', latitude: 33.8938, longitude: 35.5018, timeZone: 'Asia/Beirut'),
  Place(name: 'صيدا', latitude: 33.5571, longitude: 35.3729, timeZone: 'Asia/Beirut'),
  Place(name: 'طرابلس', latitude: 34.4367, longitude: 35.8497, timeZone: 'Asia/Beirut'),
  Place(name: 'صور', latitude: 33.2705, longitude: 35.2038, timeZone: 'Asia/Beirut'),
  Place(name: 'النبطية', latitude: 33.3789, longitude: 35.4839, timeZone: 'Asia/Beirut'),
  Place(name: 'زحلة', latitude: 33.8463, longitude: 35.9020, timeZone: 'Asia/Beirut'),
  Place(name: 'بعلبك', latitude: 34.0058, longitude: 36.2181, timeZone: 'Asia/Beirut'),
  Place(name: 'حلبا', latitude: 34.5428, longitude: 36.0797, timeZone: 'Asia/Beirut'),
  Place(name: 'مكة المكرمة', latitude: 21.4270, longitude: 39.8287, timeZone: 'Asia/Riyadh'),
  Place(name: 'المدينة المنورة', latitude: 24.5247, longitude: 39.5692, timeZone: 'Asia/Riyadh'),
  Place(name: 'الرياض', latitude: 24.7136, longitude: 46.6753, timeZone: 'Asia/Riyadh'),
  Place(name: 'جدة', latitude: 21.4858, longitude: 39.1925, timeZone: 'Asia/Riyadh'),
  Place(name: 'الدوحة', latitude: 25.2854, longitude: 51.5310, timeZone: 'Asia/Qatar'),
  Place(name: 'دبي', latitude: 25.2048, longitude: 55.2708, timeZone: 'Asia/Dubai'),
  Place(name: 'أبوظبي', latitude: 24.4539, longitude: 54.3773, timeZone: 'Asia/Dubai'),
  Place(name: 'مدينة الكويت', latitude: 29.3759, longitude: 47.9774, timeZone: 'Asia/Kuwait'),
  Place(name: 'المنامة', latitude: 26.2285, longitude: 50.5860, timeZone: 'Asia/Bahrain'),
  Place(name: 'مسقط', latitude: 23.5880, longitude: 58.3829, timeZone: 'Asia/Muscat'),
  Place(name: 'القدس', latitude: 31.7683, longitude: 35.2137, timeZone: 'Asia/Hebron'),
  Place(name: 'عمّان', latitude: 31.9454, longitude: 35.9284, timeZone: 'Asia/Amman'),
  Place(name: 'دمشق', latitude: 33.5138, longitude: 36.2765, timeZone: 'Asia/Damascus'),
  Place(name: 'بغداد', latitude: 33.3152, longitude: 44.3661, timeZone: 'Asia/Baghdad'),
  Place(name: 'النجف', latitude: 32.0259, longitude: 44.3462, timeZone: 'Asia/Baghdad'),
  Place(name: 'القاهرة', latitude: 30.0444, longitude: 31.2357, timeZone: 'Africa/Cairo'),
  Place(name: 'إسطنبول', latitude: 41.0082, longitude: 28.9784, timeZone: 'Europe/Istanbul'),
];

const Place defaultPlace = Place(
  name: 'بيروت',
  latitude: 33.8938,
  longitude: 35.5018,
  timeZone: 'Asia/Beirut',
);
