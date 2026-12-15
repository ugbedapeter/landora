import '../../../shared/enums/ad_placement.dart';
import '../../../shared/models/advertisement.dart';
import '../../../shared/models/platform_settings.dart';

/// Public, read-only platform configuration for the customer app.
/// Administrators change it through `AdminRepository`.
abstract interface class PlatformRepository {
  Future<PlatformSettings> settings();

  /// Advertisements that are active and inside their campaign window.
  Future<List<Advertisement>> liveAds(AdPlacement placement);
}
