import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/locations/data/repositories/location_repository.dart';
import 'package:landora/features/locations/data/sources/nigeria_locations.dart';

/// Official number of Local Government Areas per state (774 in total).
const _officialLgaCounts = {
  'Abia': 17,
  'Adamawa': 21,
  'Akwa Ibom': 31,
  'Anambra': 21,
  'Bauchi': 20,
  'Bayelsa': 8,
  'Benue': 23,
  'Borno': 27,
  'Cross River': 18,
  'Delta': 25,
  'Ebonyi': 13,
  'Edo': 18,
  'Ekiti': 16,
  'Enugu': 17,
  'FCT': 6,
  'Gombe': 11,
  'Imo': 27,
  'Jigawa': 27,
  'Kaduna': 23,
  'Kano': 44,
  'Katsina': 34,
  'Kebbi': 21,
  'Kogi': 21,
  'Kwara': 16,
  'Lagos': 20,
  'Nasarawa': 13,
  'Niger': 25,
  'Ogun': 20,
  'Ondo': 18,
  'Osun': 30,
  'Oyo': 33,
  'Plateau': 17,
  'Rivers': 23,
  'Sokoto': 23,
  'Taraba': 16,
  'Yobe': 17,
  'Zamfara': 14,
};

void main() {
  const repo = LocationRepository();

  test('covers all 36 states and the FCT', () {
    expect(nigerianStates, hasLength(37));
    expect(
      nigerianStates.map((s) => s.name).toSet(),
      _officialLgaCounts.keys.toSet(),
    );
  });

  test('every state has its official number of LGAs, 774 in total', () {
    for (final s in nigerianStates) {
      expect(s.lgas, hasLength(_officialLgaCounts[s.name]), reason: s.name);
      expect(
        s.lgas.toSet(),
        hasLength(s.lgas.length),
        reason: '${s.name} has duplicate LGAs',
      );
    }
    expect(repo.totalLgas, 774);
  });

  test('every state lists its capital among its cities', () {
    for (final s in nigerianStates) {
      expect(s.cities, contains(s.capital), reason: s.name);
    }
  });

  test('every state offers a useful list of cities and areas', () {
    for (final s in nigerianStates) {
      expect(s.cities.first, s.capital, reason: '${s.name}: capital first');
      expect(s.cities.length, greaterThanOrEqualTo(8), reason: s.name);
      expect(
        s.cities.map((c) => c.toLowerCase()).toSet(),
        hasLength(s.cities.length),
        reason: '${s.name} has duplicate cities',
      );
    }
  });

  test('lookups are case and space insensitive', () {
    expect(repo.stateNamed('lagos')?.name, 'Lagos');
    expect(repo.stateNamed('  akwa ibom ')?.name, 'Akwa Ibom');
    expect(repo.stateNamed('Atlantis'), isNull);
    expect(repo.lgasOf('Lagos'), contains('Eti-Osa'));
    expect(repo.lgasOf(null), isEmpty);
  });

  test('city search returns the owning state', () {
    final results = repo.searchCities('lekki');
    expect(results, isNotEmpty);
    expect(results.first.state, 'Lagos');
  });
}
