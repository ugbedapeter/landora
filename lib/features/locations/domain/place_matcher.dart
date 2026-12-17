import 'detected_location.dart';
import 'nigerian_state.dart';

/// One address as a geocoder describes it. Field names follow the
/// platform geocoders (Android `Address`, iOS `CLPlacemark`).
class RawPlace {
  const RawPlace({
    this.isoCountryCode,
    this.administrativeArea,
    this.subAdministrativeArea,
    this.locality,
    this.subLocality,
  });

  /// "NG" for Nigeria.
  final String? isoCountryCode;

  /// The state: "Lagos", "Lagos State", "Federal Capital Territory".
  final String? administrativeArea;

  /// Usually the LGA: "Eti-Osa", "Abuja Municipal Area Council".
  final String? subAdministrativeArea;

  /// Town or city: "Lagos", "Ikeja", "Abuja".
  final String? locality;

  /// Neighbourhood: "Lekki", "Wuse 2".
  final String? subLocality;
}

/// Turns geocoder place names into Landora's reference names.
///
/// Geocoders spell Nigerian places in many ways ("Lagos State", "Shomolu"
/// for Somolu, "Abuja Municipal Area Council"), so names are compared
/// without case, punctuation or suffixes like "State" and "LGA", and a
/// one-letter spelling difference is accepted when only one name is that
/// close.
class PlaceMatcher {
  const PlaceMatcher(this._states);

  final List<NigerianState> _states;

  /// [LocationIssue.notInNigeria] or [LocationIssue.notRecognised] are
  /// thrown as a [LocationLookupException] when no place can be used.
  /// Places are tried in order; the first one in a known state wins.
  DetectedLocation match(List<RawPlace> places) {
    var sawNigeria = false;
    for (final place in places) {
      final country = place.isoCountryCode?.trim().toUpperCase();
      if (country != null && country.isNotEmpty && country != 'NG') continue;
      sawNigeria = true;
      final state = _matchState(place);
      if (state == null) continue;
      return _detail(state, place);
    }
    throw LocationLookupException(
      sawNigeria || places.isEmpty
          ? LocationIssue.notRecognised
          : LocationIssue.notInNigeria,
    );
  }

  NigerianState? _matchState(RawPlace place) {
    for (final raw in [place.administrativeArea, place.locality]) {
      final k = _stateKey(raw);
      if (k.isEmpty) continue;
      if (_fctAliases.contains(k)) {
        return _states.where((s) => s.isFct).firstOrNull;
      }
      final hit = _closest(k, _states, (s) => _stateKey(s.name));
      if (hit != null) return hit;
    }
    return null;
  }

  DetectedLocation _detail(NigerianState state, RawPlace place) {
    final candidates = [
      place.subAdministrativeArea,
      place.locality,
      place.subLocality,
    ];

    String? lga;
    for (final raw in candidates) {
      final k = _lgaKey(raw);
      if (k.isEmpty) continue;
      if (state.isFct && k == 'municipal') {
        lga = 'Abuja Municipal';
        break;
      }
      lga = _closest(k, state.lgas, _lgaKey);
      if (lga != null) break;
    }

    // The neighbourhood first: "Lekki" says more than the city "Lagos".
    String? knownCity;
    for (final raw in [place.subLocality, place.locality]) {
      final k = _key(raw);
      if (k.isEmpty) continue;
      knownCity = _closest(k, state.cities, _key);
      if (knownCity != null) break;
    }
    if (knownCity != null) {
      return DetectedLocation(
        state: state.name,
        lga: lga,
        city: knownCity,
        cityIsKnown: true,
      );
    }

    // An unlisted area is still a useful pre-fill, unless it only repeats
    // the state's name.
    final stateKey = _stateKey(state.name);
    final rawCity = [place.subLocality, place.locality]
        .map((s) => s?.trim() ?? '')
        .where((s) => s.isNotEmpty && _stateKey(s) != stateKey)
        .firstOrNull;
    return DetectedLocation(state: state.name, lga: lga, city: rawCity);
  }

  static const _fctAliases = {
    'fct',
    'federalcapitalterritory',
    'abujafederalcapitalterritory',
    'abuja',
  };

  /// Lowercase letters and digits only.
  static String _key(String? s) =>
      (s ?? '').toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');

  static String _stateKey(String? s) {
    final k = _key(s);
    return k.endsWith('state') && k.length > 5
        ? k.substring(0, k.length - 5)
        : k;
  }

  static final _lgaSuffix = RegExp(
    r'(localgovernmentarea|localgovernment|areacouncil|lga)$',
  );

  static String _lgaKey(String? s) => _key(s).replaceFirst(_lgaSuffix, '');

  /// The one item whose key equals [k], or failing that the only item one
  /// edit away from it. Short names must match exactly.
  static T? _closest<T>(String k, Iterable<T> items, String Function(T) key) {
    T? near;
    var nearCount = 0;
    for (final item in items) {
      final ik = key(item);
      if (ik == k) return item;
      if (k.length >= 5 && _withinOneEdit(ik, k)) {
        near = item;
        nearCount++;
      }
    }
    return nearCount == 1 ? near : null;
  }

  /// Whether [a] becomes [b] with at most one insertion, deletion or
  /// substitution.
  static bool _withinOneEdit(String a, String b) {
    if ((a.length - b.length).abs() > 1) return false;
    var i = 0, j = 0, edits = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
        continue;
      }
      if (++edits > 1) return false;
      if (a.length > b.length) {
        i++;
      } else if (a.length < b.length) {
        j++;
      } else {
        i++;
        j++;
      }
    }
    return edits + (a.length - i) + (b.length - j) <= 1;
  }
}
