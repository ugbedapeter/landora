import '../../../../shared/models/paged_result.dart';
import '../../../../shared/models/property.dart';
import '../entities/property_search_query.dart';

/// Public, read-only access to the marketplace catalogue. Only published
/// listings are ever returned (enforced by row-level security as well).
/// Agents manage their own listings through `AgentListingRepository`.
abstract interface class PropertyRepository {
  Future<List<Property>> featured({int limit = 8});

  Future<List<Property>> recent({int limit = 8});

  Future<PagedResult<Property>> search(
    PropertySearchQuery query, {
    int page = 0,
    int pageSize = 12,
  });

  Future<Property> byId(String id);

  /// Published listings with the same category, closest in location.
  Future<List<Property>> similar(Property property, {int limit = 4});

  /// An agent's published listings, newest first.
  Future<List<Property>> byAgent(String agentId);

  /// Published listings among [ids] (for saved properties).
  Future<List<Property>> byIds(Iterable<String> ids);
}
