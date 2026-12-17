import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';

import '../domain/detected_location.dart';
import '../domain/place_matcher.dart';
import 'repositories/location_repository.dart';

/// Finds which state, LGA and city the device is in.
abstract interface class DeviceLocationService {
  /// Whether this build can locate the device at all. Controls that use
  /// the location are hidden when it can't.
  bool get isSupported;

  /// Asks for permission if needed, then locates the device. Throws a
  /// [LocationLookupException] explaining any failure.
  Future<DetectedLocation> locate();

  /// Opens the device settings that fix [issue] (location services, or
  /// this app's permissions).
  Future<void> openSettings(LocationIssue issue);
}

/// Locates the device with its own location services and turns the
/// coordinates into place names with the phone's built-in geocoder
/// (Android `Geocoder`, iOS `CLGeocoder`).
///
/// Coordinates are used once and never stored or sent to Landora. Only
/// coarse (area-level) accuracy is asked for: enough to tell the LGA.
/// The platform geocoders don't exist on the web or desktop, so
/// [isSupported] is false there.
class PhoneDeviceLocationService implements DeviceLocationService {
  PhoneDeviceLocationService(this._matcher);

  final PlaceMatcher _matcher;

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<DetectedLocation> locate() async {
    if (!isSupported) {
      throw const LocationLookupException(LocationIssue.unsupported);
    }
    final position = await _position();
    final List<geocoding.Placemark> marks;
    try {
      // English names whatever the phone's language, to match the
      // reference data.
      marks = await geocoding.Geocoding(locale: const Locale('en', 'NG'))
          .placemarkFromCoordinates(position.latitude, position.longitude);
    } catch (_) {
      // No network, or the geocoder had no answer for this point.
      throw const LocationLookupException(LocationIssue.failed);
    }
    return _matcher.match([
      for (final m in marks)
        RawPlace(
          isoCountryCode: m.isoCountryCode,
          administrativeArea: m.administrativeArea,
          subAdministrativeArea: m.subAdministrativeArea,
          locality: m.locality,
          subLocality: m.subLocality,
        ),
    ]);
  }

  Future<Position> _position() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationLookupException(LocationIssue.serviceDisabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
        case LocationPermission.unableToDetermine:
          throw const LocationLookupException(LocationIssue.permissionDenied);
        case LocationPermission.deniedForever:
          throw const LocationLookupException(
            LocationIssue.permissionDeniedForever,
          );
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } on TimeoutException {
        // Indoors a fresh fix can take long; a recent one is close enough
        // to tell the area.
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) return last;
        rethrow;
      }
    } on LocationLookupException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const LocationLookupException(LocationIssue.serviceDisabled);
    } on PermissionDeniedException {
      throw const LocationLookupException(LocationIssue.permissionDenied);
    } catch (_) {
      throw const LocationLookupException(LocationIssue.failed);
    }
  }

  @override
  Future<void> openSettings(LocationIssue issue) async {
    if (issue == LocationIssue.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}

final deviceLocationServiceProvider = Provider<DeviceLocationService>(
  (ref) => PhoneDeviceLocationService(
    PlaceMatcher(ref.watch(locationRepositoryProvider).states),
  ),
);
