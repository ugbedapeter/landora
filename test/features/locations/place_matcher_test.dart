import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/locations/data/sources/nigeria_locations.dart';
import 'package:landora/features/locations/domain/detected_location.dart';
import 'package:landora/features/locations/domain/place_matcher.dart';

void main() {
  const matcher = PlaceMatcher(nigerianStates);

  DetectedLocation match(RawPlace p) => matcher.match([p]);

  Matcher throwsIssue(LocationIssue issue) => throwsA(
    isA<LocationLookupException>().having((e) => e.issue, 'issue', issue),
  );

  test('a Lekki address gives Lagos, Eti-Osa and the known area', () {
    final d = match(
      const RawPlace(
        isoCountryCode: 'NG',
        administrativeArea: 'Lagos',
        subAdministrativeArea: 'Eti-Osa',
        locality: 'Lagos',
        subLocality: 'Lekki',
      ),
    );
    expect(d.state, 'Lagos');
    expect(d.lga, 'Eti-Osa');
    expect(d.city, 'Lekki');
    expect(d.cityIsKnown, isTrue);
  });

  test('"State" and "LGA" suffixes, case and punctuation are ignored', () {
    final d = match(
      const RawPlace(
        administrativeArea: 'RIVERS STATE',
        subAdministrativeArea: 'Obio-Akpor Local Government Area',
        locality: 'Port Harcourt',
      ),
    );
    expect(d.state, 'Rivers');
    expect(d.lga, 'Obio/Akpor');
    expect(d.city, 'Port Harcourt');
  });

  test('the FCT is recognised by its long name and area councils', () {
    final d = match(
      const RawPlace(
        isoCountryCode: 'NG',
        administrativeArea: 'Federal Capital Territory',
        subAdministrativeArea: 'Abuja Municipal Area Council',
        locality: 'Abuja',
        subLocality: 'Wuse 2',
      ),
    );
    expect(d.state, 'FCT');
    expect(d.lga, 'Abuja Municipal');
    expect(d.city, 'Wuse 2');

    expect(
      match(
        const RawPlace(
          administrativeArea: 'FCT',
          subAdministrativeArea: 'Municipal Area Council',
        ),
      ).lga,
      'Abuja Municipal',
    );
  });

  test('one-letter spelling differences are accepted', () {
    final d = match(
      const RawPlace(
        administrativeArea: 'Lagos',
        subAdministrativeArea: 'Somolu',
        subLocality: 'Bariga',
      ),
    );
    expect(d.lga, 'Somolu');

    expect(
      match(
        const RawPlace(
          administrativeArea: 'Lagos',
          subAdministrativeArea: 'Shomolu',
        ),
      ).lga,
      'Somolu',
    );
    expect(
      match(const RawPlace(administrativeArea: 'Nassarawa State')).state,
      'Nasarawa',
    );
  });

  test('an unlisted area is kept as free text, but not the state name', () {
    final d = match(
      const RawPlace(
        administrativeArea: 'Lagos',
        subAdministrativeArea: 'Alimosho',
        locality: 'Lagos',
        subLocality: 'Some New Estate',
      ),
    );
    expect(d.lga, 'Alimosho');
    expect(d.city, 'Some New Estate');
    expect(d.cityIsKnown, isFalse);

    final bare = match(
      const RawPlace(administrativeArea: 'Lagos', locality: 'Lagos'),
    );
    expect(bare.city, isNull);
    expect(bare.lga, isNull);
  });

  test('later places are tried when the first has no state', () {
    final d = matcher.match(const [
      RawPlace(isoCountryCode: 'NG'),
      RawPlace(isoCountryCode: 'NG', administrativeArea: 'Oyo'),
    ]);
    expect(d.state, 'Oyo');
  });

  test('outside Nigeria, or an unknown state, is explained', () {
    expect(
      () => match(
        const RawPlace(
          isoCountryCode: 'GH',
          administrativeArea: 'Greater Accra',
        ),
      ),
      throwsIssue(LocationIssue.notInNigeria),
    );
    expect(
      () => match(
        const RawPlace(isoCountryCode: 'NG', administrativeArea: 'Atlantis'),
      ),
      throwsIssue(LocationIssue.notRecognised),
    );
    expect(
      () => matcher.match(const []),
      throwsIssue(LocationIssue.notRecognised),
    );
  });

  test('short names must match exactly', () {
    // "Ado" (Benue) is one letter from "Ido" (Oyo LGA) and "Ondo" etc.;
    // short keys never fuzzy-match.
    final d = match(
      const RawPlace(administrativeArea: 'Benue', subAdministrativeArea: 'Odo'),
    );
    expect(d.lga, isNull);
  });

  test('label reads naturally', () {
    expect(
      const DetectedLocation(
        state: 'Lagos',
        lga: 'Eti-Osa',
        city: 'Lekki',
      ).label,
      'Lekki, Eti-Osa, Lagos',
    );
    expect(const DetectedLocation(state: 'FCT').label, 'FCT (Abuja)');
  });
}
