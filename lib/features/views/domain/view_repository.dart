/// Counts views of listings and adverts.
///
/// A view is counted once per viewer a day: the signed-in user, or the
/// device ([deviceKey]) when signed out. Owners' own views, and views of
/// listings that aren't published or adverts that aren't live, are
/// ignored. Counts are read through the listing and advert repositories.
abstract interface class ViewRepository {
  Future<void> recordListingView(
    String propertyId, {
    required String? userId,
    required String deviceKey,
  });

  Future<void> recordAdView(
    String advertisementId, {
    required String? userId,
    required String deviceKey,
  });
}
