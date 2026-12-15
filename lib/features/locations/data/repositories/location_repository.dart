import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/location_area.dart';
import '../../domain/nigerian_state.dart';
import '../sources/nigeria_locations.dart';

/// Read-only access to Nigerian administrative locations. Widgets never
/// embed location lists; they go through this repository.
class LocationRepository {
  const LocationRepository([this._states = nigerianStates]);

  final List<NigerianState> _states;

  List<NigerianState> get states => _states;

  NigerianState? stateNamed(String? name) {
    if (name == null) return null;
    final key = _normalise(name);
    return _states
        .where(
          (s) => _normalise(s.name) == key || _normalise(s.displayName) == key,
        )
        .firstOrNull;
  }

  List<String> lgasOf(String? state) => stateNamed(state)?.lgas ?? const [];

  List<String> citiesOf(String? state) => stateNamed(state)?.cities ?? const [];

  /// Free-text suggestions across all states: "Lekki, Lagos".
  List<({String city, String state})> searchCities(
    String query, {
    int limit = 8,
  }) {
    final q = _normalise(query);
    if (q.isEmpty) return const [];
    final results = <({String city, String state})>[];
    for (final s in _states) {
      for (final c in s.cities) {
        if (_normalise(c).contains(q)) results.add((city: c, state: s.name));
      }
    }
    results.sort((a, b) {
      final aStarts = _normalise(a.city).startsWith(q) ? 0 : 1;
      final bStarts = _normalise(b.city).startsWith(q) ? 0 : 1;
      return aStarts.compareTo(bStarts);
    });
    return results.take(limit).toList();
  }

  int get totalLgas => _states.fold(0, (sum, s) => sum + s.lgas.length);

  static String _normalise(String s) => s.trim().toLowerCase();
}

final locationRepositoryProvider = Provider(
  (ref) => const LocationRepository(),
);

/// Areas featured on the homepage. Each is a filter shortcut; images are
/// neutral property photography, not claims about the area.
final popularLocationsProvider = Provider<List<LocationArea>>(
  (ref) => const [
    LocationArea(id: 'lekki', name: 'Lekki', state: 'Lagos', imageUrl: _lekki),
    LocationArea(id: 'ikoyi', name: 'Ikoyi', state: 'Lagos', imageUrl: _ikoyi),
    LocationArea(
      id: 'maitama',
      name: 'Maitama',
      state: 'FCT',
      imageUrl: _maitama,
    ),
    LocationArea(
      id: 'victoria-island',
      name: 'Victoria Island',
      state: 'Lagos',
      imageUrl: _vi,
    ),
    LocationArea(
      id: 'asokoro',
      name: 'Asokoro',
      state: 'FCT',
      imageUrl: _asokoro,
    ),
    LocationArea(
      id: 'port-harcourt',
      name: 'Port Harcourt',
      state: 'Rivers',
      imageUrl: _phc,
    ),
  ],
);

const _u = 'https://images.unsplash.com/photo-';
const _q = '?auto=format&fit=crop&w=900&q=75';
const _lekki = '${_u}1600596542815-ffad4c1539a9$_q';
const _ikoyi = '${_u}1600210492486-724fe5c67fb0$_q';
const _maitama = '${_u}1613490493576-7fde63acd811$_q';
const _vi = '${_u}1486406146926-c627a92ad1ab$_q';
const _asokoro = '${_u}1600566753190-17f0baa2a6c3$_q';
const _phc = '${_u}1580587771525-78b9dba3b914$_q';
