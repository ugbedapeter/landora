import 'package:landora/features/locations/data/device_location_service.dart';
import 'package:landora/features/locations/domain/detected_location.dart';

/// A device location for tests: answers with [result], or fails with
/// [issue]. With [isSupported] false the location controls stay hidden,
/// as on the web.
class FakeDeviceLocationService implements DeviceLocationService {
  FakeDeviceLocationService({this.result, this.issue, this.isSupported = true});

  /// Hidden location controls: the default in tests.
  FakeDeviceLocationService.unsupported() : this(isSupported: false);

  final DetectedLocation? result;
  final LocationIssue? issue;

  @override
  final bool isSupported;

  int calls = 0;
  final openedSettings = <LocationIssue>[];

  @override
  Future<DetectedLocation> locate() async {
    calls++;
    if (issue case final i?) throw LocationLookupException(i);
    final r = result;
    if (r == null) {
      throw const LocationLookupException(LocationIssue.failed);
    }
    return r;
  }

  @override
  Future<void> openSettings(LocationIssue issue) async {
    openedSettings.add(issue);
  }
}
