import '../../../../shared/enums/listing_status.dart';
import '../../../../shared/models/property.dart';
import '../entities/listing_input.dart';

typedef UploadProgress = void Function(int done, int total);

/// An agent's management view of their own listings, in every status.
///
/// Implementations must enforce `ListingStatusPolicy` for the agent actor:
/// agents can never move a listing to published or rejected.
abstract interface class AgentListingRepository {
  Future<List<Property>> myListings(String agentId);

  Future<Property> getListing(String agentId, String id);

  /// Creates or updates a listing and syncs its photos.
  ///
  /// With [submit], the listing is validated and moved to pending review.
  /// Otherwise a new listing is saved as a draft, and edits to a published
  /// listing send it back for review.
  ///
  /// New photos are validated (JPG, PNG or WebP, by content, up to 10 MB)
  /// and uploaded one by one; [onProgress] reports `(uploaded, total)`.
  Future<Property> save(
    String agentId,
    ListingInput input, {
    bool submit = false,
    UploadProgress? onProgress,
  });

  /// Applies an agent status action (submit, archive, mark sold/rented…).
  Future<Property> changeStatus(String agentId, String id, ListingStatus to);
}
