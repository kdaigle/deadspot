import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Exception for location service errors
class LocationServiceException implements Exception {
  final String message;
  final LocationPermission? permission;

  LocationServiceException(this.message, {this.permission});

  @override
  String toString() => 'LocationServiceException: $message';
}

/// Location service for getting device location
class LocationService {
  /// Default location settings
  static const LocationSettings _defaultSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10, // Minimum distance (in meters) to trigger update
  );

  /// High accuracy location settings (for speed tests)
  static const LocationSettings _highAccuracySettings = LocationSettings(
    accuracy: LocationAccuracy.best,
    distanceFilter: 5,
  );

  /// Low power location settings (for background)
  static const LocationSettings _lowPowerSettings = LocationSettings(
    accuracy: LocationAccuracy.low,
    distanceFilter: 100,
  );

  /// Stream subscription for location updates
  StreamSubscription<Position>? _positionSubscription;

  /// Controller for location stream
  final StreamController<LatLng> _locationController =
      StreamController<LatLng>.broadcast();

  /// Stream of location updates
  Stream<LatLng> get locationStream => _locationController.stream;

  /// Last known position
  Position? _lastPosition;

  /// Get last known location
  LatLng? get lastKnownLocation => _lastPosition != null
      ? LatLng(_lastPosition!.latitude, _lastPosition!.longitude)
      : null;

  /// Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  /// Check current permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  /// Request location permission
  Future<LocationPermission> requestPermission() async {
    return await Geolocator.requestPermission();
  }

  /// Ensure we have location permission
  ///
  /// Returns true if permission is granted, throws otherwise.
  Future<bool> ensurePermission() async {
    final serviceEnabled = await isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceException(
        'Location services are disabled. Please enable location services.',
      );
    }

    var permission = await checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await requestPermission();
      if (permission == LocationPermission.denied) {
        throw LocationServiceException(
          'Location permission denied.',
          permission: permission,
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw LocationServiceException(
        'Location permission permanently denied. Please enable in settings.',
        permission: permission,
      );
    }

    return true;
  }

  /// Get current location
  ///
  /// Uses high accuracy settings by default for speed tests.
  Future<LatLng> getCurrentLocation({
    LocationAccuracyLevel accuracy = LocationAccuracyLevel.high,
    Duration? timeout,
  }) async {
    // Ensure permission first
    await ensurePermission();

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: _getSettings(accuracy),
      ).timeout(timeout ?? const Duration(seconds: 30));

      _lastPosition = position;
      final location = LatLng(position.latitude, position.longitude);
      _locationController.add(location);

      return location;
    } on TimeoutException {
      throw LocationServiceException('Location request timed out');
    } catch (e) {
      throw LocationServiceException('Failed to get location: $e');
    }
  }

  /// Get last known location (fast, may be stale)
  Future<LatLng?> getLastKnownLocation() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position != null) {
        _lastPosition = position;
        return LatLng(position.latitude, position.longitude);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Start listening to location updates
  Future<void> startLocationUpdates({
    LocationAccuracyLevel accuracy = LocationAccuracyLevel.medium,
    void Function(LatLng location)? onLocationUpdate,
    void Function(Object error)? onError,
  }) async {
    await ensurePermission();

    // Cancel existing subscription
    await stopLocationUpdates();

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: _getSettings(accuracy),
    ).listen(
      (position) {
        _lastPosition = position;
        final location = LatLng(position.latitude, position.longitude);
        _locationController.add(location);
        onLocationUpdate?.call(location);
      },
      onError: (error) {
        onError?.call(error);
      },
    );
  }

  /// Stop listening to location updates
  Future<void> stopLocationUpdates() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
  }

  /// Calculate distance between two points in meters
  double distanceBetween(LatLng from, LatLng to) {
    return Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
  }

  /// Calculate bearing between two points
  double bearingBetween(LatLng from, LatLng to) {
    return Geolocator.bearingBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
  }

  /// Open location settings
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  /// Open app settings (for permission)
  Future<bool> openAppSettings() async {
    return await Geolocator.openAppSettings();
  }

  /// Get settings for accuracy level
  LocationSettings _getSettings(LocationAccuracyLevel level) {
    switch (level) {
      case LocationAccuracyLevel.high:
        return _highAccuracySettings;
      case LocationAccuracyLevel.low:
        return _lowPowerSettings;
      case LocationAccuracyLevel.medium:
      default:
        return _defaultSettings;
    }
  }

  /// Dispose resources
  void dispose() {
    stopLocationUpdates();
    _locationController.close();
  }
}

/// Location accuracy levels
enum LocationAccuracyLevel {
  /// High accuracy - best for speed tests
  high,

  /// Medium accuracy - balanced
  medium,

  /// Low accuracy - battery saving
  low,
}

/// Extension for Position to LatLng conversion
extension PositionExtension on Position {
  /// Convert to LatLng
  LatLng toLatLng() => LatLng(latitude, longitude);
}
