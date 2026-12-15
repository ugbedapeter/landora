import '../../../core/errors/failure.dart';
import '../../../shared/enums/listing_status.dart';

/// Who is changing a listing's status.
enum ListingActor { agent, admin }

/// Allowed listing status transitions.
///
/// Agents can never publish or reject — those are admin review outcomes.
/// The same rules are enforced in the database (see the
/// `enforce_listing_status_transition` trigger), so a modified client
/// cannot bypass them.
abstract final class ListingStatusPolicy {
  static const Map<ListingStatus, Set<ListingStatus>> _agent = {
    ListingStatus.draft: {ListingStatus.pendingReview, ListingStatus.archived},
    ListingStatus.rejected: {
      ListingStatus.draft,
      ListingStatus.pendingReview,
      ListingStatus.archived,
    },
    ListingStatus.pendingReview: {ListingStatus.draft, ListingStatus.archived},
    ListingStatus.published: {
      ListingStatus.sold,
      ListingStatus.rented,
      ListingStatus.archived,
      ListingStatus.pendingReview,
    },
    ListingStatus.sold: {ListingStatus.archived},
    ListingStatus.rented: {ListingStatus.archived, ListingStatus.draft},
    ListingStatus.archived: {ListingStatus.draft},
  };

  static const Map<ListingStatus, Set<ListingStatus>> _admin = {
    ListingStatus.pendingReview: {
      ListingStatus.published,
      ListingStatus.rejected,
    },
    ListingStatus.published: {ListingStatus.rejected, ListingStatus.archived},
  };

  static bool canTransition(
    ListingStatus from,
    ListingStatus to,
    ListingActor actor,
  ) {
    if (from == to) return false;
    final table = actor == ListingActor.agent ? _agent : _admin;
    return table[from]?.contains(to) ?? false;
  }

  /// Throws a [ValidationFailure] describing why a transition is refused.
  static void ensure(ListingStatus from, ListingStatus to, ListingActor actor) {
    if (canTransition(from, to, actor)) return;
    if (actor == ListingActor.agent &&
        (to == ListingStatus.published || to == ListingStatus.rejected)) {
      throw const ValidationFailure(
        'Listings are published or rejected by the Landora review team.',
      );
    }
    throw ValidationFailure(
      'A ${from.label.toLowerCase()} listing can’t be moved to ${to.label.toLowerCase()}.',
    );
  }

  /// Agent actions offered in the UI for a listing in [status].
  static List<ListingStatus> agentActions(ListingStatus status) =>
      (_agent[status] ?? const <ListingStatus>{}).toList();

  /// Saving content changes to a live listing sends it back for review, so
  /// edits are always checked before customers see them.
  static ListingStatus statusAfterAgentEdit(ListingStatus current) =>
      switch (current) {
        ListingStatus.published => ListingStatus.pendingReview,
        ListingStatus.archived || ListingStatus.rejected => ListingStatus.draft,
        _ => current,
      };
}
