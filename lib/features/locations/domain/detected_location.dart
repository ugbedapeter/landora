/// Where the device is, in Landora's own location names.
///
/// [state] and [lga] are always names from the built-in reference data, so
/// they match listings exactly. [city] is a known city or area of [state]
/// when [cityIsKnown] is true; otherwise it is the geocoder's own locality
/// name, which is good for pre-filling a form but may match no listing.
class DetectedLocation {
  const DetectedLocation({
    required this.state,
    this.lga,
    this.city,
    this.cityIsKnown = false,
  });

  final String state;
  final String? lga;
  final String? city;
  final bool cityIsKnown;

  /// "Lekki, Eti-Osa, Lagos": for messages.
  String get label => [
    ?city,
    if (lga != null && lga != city) lga!,
    state == 'FCT' ? 'FCT (Abuja)' : state,
  ].join(', ');

  @override
  bool operator ==(Object other) =>
      other is DetectedLocation &&
      other.state == state &&
      other.lga == lga &&
      other.city == city &&
      other.cityIsKnown == cityIsKnown;

  @override
  int get hashCode => Object.hash(state, lga, city, cityIsKnown);

  @override
  String toString() => 'DetectedLocation($label)';
}

/// Why the device's location couldn't be found.
enum LocationIssue {
  /// This platform has no geocoder (the web and desktop builds).
  unsupported('Finding your location works in the Landora mobile app.'),
  serviceDisabled('Turn on location services to use your current location.'),
  permissionDenied('Allow location access to use your current location.'),
  permissionDeniedForever(
    'Location access is turned off for Landora. '
    'You can allow it in Settings.',
  ),
  notInNigeria(
    'You seem to be outside Nigeria. Choose a state and city instead.',
  ),
  notRecognised(
    'We couldn\'t match your location to a Nigerian state. '
    'Choose it from the list instead.',
  ),
  failed('We couldn\'t find your location. Please try again.');

  const LocationIssue(this.message);

  /// Plain-language explanation for the user.
  final String message;

  /// Whether the fix is in the device's settings.
  bool get hasSettingsFix =>
      this == serviceDisabled || this == permissionDeniedForever;
}

class LocationLookupException implements Exception {
  const LocationLookupException(this.issue);

  final LocationIssue issue;

  @override
  String toString() => 'LocationLookupException(${issue.name})';
}
