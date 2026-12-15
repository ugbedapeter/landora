import '../../../core/services/file_picker_service.dart';
import '../../../shared/enums/verification_enums.dart';
import '../../../shared/models/verification.dart';

/// Agent verification: plans, the application, supporting documents and
/// the subscription record.
///
/// Agents can create, edit and submit their application. Only
/// administrators can move it to under review, approved or rejected, and
/// only approval (plus payment, later) activates a subscription. The
/// database enforces this; implementations never set those states.
abstract interface class VerificationRepository {
  /// Active monthly plans, cheapest first.
  Future<List<SubscriptionPlan>> plans();

  /// The agent's application, or null if they haven't started.
  Future<VerificationApplication?> application(String agentId);

  /// Creates or updates the agent's application while it is editable.
  Future<VerificationApplication> saveApplication(
    VerificationApplication application,
  );

  /// Uploads a document to private storage and attaches it, replacing any
  /// existing document of the same type.
  Future<VerificationApplication> uploadDocument(
    String agentId,
    VerificationDocumentType type,
    PickedFile file,
  );

  Future<VerificationApplication> removeDocument(
    String agentId,
    String documentId,
  );

  /// Sends the application to the admin review queue.
  Future<VerificationApplication> submit(String agentId);

  Future<AgentSubscription?> subscription(String agentId);

  /// A short-lived link to the agent's own uploaded document, for previews
  /// (e.g. their passport photograph).
  Future<String> documentPreviewUrl(VerificationDocument document);
}
