import '../../../shared/enums/inspection_status.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/inspection.dart';
import '../../../shared/models/property.dart';

/// Inspection requests between customers and agents.
///
/// Row-level security: only the customer and agent on a request can read
/// or change it, and only along the moves in `InspectionRules`.
abstract interface class InspectionRepository {
  /// Requests a viewing of a published listing.
  Future<InspectionRequest> request({
    required Property property,
    required AppUser customer,
    required DateTime scheduledFor,
    required String phone,
    String? note,
  });

  Future<List<InspectionRequest>> agentInspections(String agentId);

  Future<List<InspectionRequest>> customerInspections(String customerId);

  /// Start times already requested or agreed at a listing. Returns times
  /// only, never who booked them.
  Future<Set<DateTime>> bookedSlots(String propertyId);

  /// Moves a request to [to] as [userId] (its customer or agent).
  /// [proposedFor] is required when the agent suggests a new time.
  Future<InspectionRequest> update(
    String userId,
    String id,
    InspectionStatus to, {
    DateTime? proposedFor,
    String? note,
  });
}
