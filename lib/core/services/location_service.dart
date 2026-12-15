import 'package:geolocator/geolocator.dart';

import '../data/admin_store.dart';

enum LocationStatus { inside, outside, noOffice, serviceOff, denied, mocked }

class LocationCheck {
  const LocationCheck(
    this.status, {
    this.position,
    this.distanceMeters,
    this.radiusMeters,
  });

  final LocationStatus status;
  final Position? position;
  final double? distanceMeters;
  final double? radiusMeters;
}

/// Finds the phone and compares it with the office set by the admin.
class LocationService {
  LocationService._();

  static final LocationService instance = LocationService._();

  /// Asks for permission if needed. Never throws for normal GPS problems.
  Future<Position?> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return null;
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Future<LocationCheck> checkAtOffice() async {
    final OfficeLocation? office = await AdminStore.instance.loadOffice();
    if (office == null) {
      return const LocationCheck(LocationStatus.noOffice);
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationCheck(LocationStatus.serviceOff);
    }
    final Position? position = await currentPosition();
    if (position == null) {
      return const LocationCheck(LocationStatus.denied);
    }
    // Fake-GPS apps report mocked positions on Android.
    if (position.isMocked) {
      return LocationCheck(
        LocationStatus.mocked,
        position: position,
        radiusMeters: office.radiusMeters,
      );
    }
    final double distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      office.lat,
      office.lng,
    );
    return LocationCheck(
      isInside(distance, office.radiusMeters)
          ? LocationStatus.inside
          : LocationStatus.outside,
      position: position,
      distanceMeters: distance,
      radiusMeters: office.radiusMeters,
    );
  }

  /// GPS accuracy is often 10-30 m, so the edge of the radius counts as inside.
  static bool isInside(double distanceMeters, double radiusMeters) =>
      distanceMeters <= radiusMeters;
}
