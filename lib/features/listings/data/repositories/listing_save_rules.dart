import '../../../../core/errors/failure.dart';
import '../../../../shared/enums/listing_status.dart';
import '../../domain/entities/listing_input.dart';
import '../../domain/listing_status_policy.dart';
import '../../domain/listing_validator.dart';

/// Status a listing should have after an agent saves [input]. Shared by
/// every [AgentListingRepository] implementation.
///
/// Throws [ValidationFailure] if the input can't be saved or submitted.
ListingStatus statusAfterSave(
  ListingInput input, {
  required ListingStatus? current,
  required bool submit,
}) {
  if (current != null && !current.isEditableByAgent) {
    throw ValidationFailure(
      '${current.label} listings can’t be edited. Relist it as a new draft first.',
    );
  }
  final draftErrors = ListingValidator.draftErrors(input);
  if (draftErrors.isNotEmpty) throw ValidationFailure(draftErrors.first);

  final afterEdit = current == null
      ? ListingStatus.draft
      : ListingStatusPolicy.statusAfterAgentEdit(current);
  if (!submit) return afterEdit;

  final errors = ListingValidator.submitErrors(input);
  if (errors.isNotEmpty) throw ValidationFailure(errors.first);
  if (afterEdit != ListingStatus.pendingReview) {
    ListingStatusPolicy.ensure(
      afterEdit,
      ListingStatus.pendingReview,
      ListingActor.agent,
    );
  }
  return ListingStatus.pendingReview;
}

/// Re-validates a stored listing before an agent submits it for review
/// from the listings screen (outside the editor).
void ensureSubmittable(ListingInput input) {
  final errors = ListingValidator.submitErrors(input);
  if (errors.isNotEmpty) {
    throw ValidationFailure(
      'Complete the listing before submitting: ${errors.first}',
    );
  }
}
