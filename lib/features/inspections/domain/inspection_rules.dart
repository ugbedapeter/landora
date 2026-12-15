import '../../../core/errors/failure.dart';
import '../../../shared/enums/inspection_status.dart';
import '../../../shared/models/inspection.dart';

/// Scheduling and status rules for inspections. The database enforces the
/// same rules (`enforce_inspection_rules`), so these checks are for fast,
/// friendly feedback rather than security.
abstract final class InspectionRules {
  /// Viewing slots start on the hour, 9 AM to 5 PM (local time).
  static const slotHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

  /// How far ahead a viewing can be booked.
  static const bookableDays = 60;

  /// Minimum notice for the agent.
  static const minNotice = Duration(hours: 2);

  static const maxNoteLength = 500;

  /// Why [when] can't be booked, or null if it can.
  static String? validateSlot(DateTime when, {required DateTime now}) {
    if (when.minute != 0 ||
        when.second != 0 ||
        !slotHours.contains(when.hour)) {
      return 'Choose one of the time slots between 9 AM and 5 PM';
    }
    if (when.isBefore(now.add(minNotice))) {
      return 'Choose a time at least ${minNotice.inHours} hours from now';
    }
    final lastDay = DateTime(now.year, now.month, now.day + bookableDays + 1);
    if (!when.isBefore(lastDay)) {
      return 'Choose a date within the next $bookableDays days';
    }
    return null;
  }

  static const Map<InspectionStatus, Set<InspectionStatus>> _agent = {
    InspectionStatus.pending: {
      InspectionStatus.accepted,
      InspectionStatus.declined,
      InspectionStatus.rescheduled,
    },
    InspectionStatus.accepted: {
      InspectionStatus.rescheduled,
      InspectionStatus.completed,
      InspectionStatus.cancelled,
    },
    InspectionStatus.rescheduled: {InspectionStatus.cancelled},
  };

  static const Map<InspectionStatus, Set<InspectionStatus>> _customer = {
    InspectionStatus.pending: {InspectionStatus.cancelled},
    InspectionStatus.accepted: {InspectionStatus.cancelled},
    // Accepting the agent's proposed time.
    InspectionStatus.rescheduled: {
      InspectionStatus.accepted,
      InspectionStatus.cancelled,
    },
  };

  /// Why [actor] can't move [request] to [to] at [now], or null if allowed.
  static String? refusal(
    InspectionRequest request,
    InspectionStatus to,
    InspectionActor actor, {
    required DateTime now,
  }) {
    final table = actor == InspectionActor.agent ? _agent : _customer;
    if (!(table[request.status]?.contains(to) ?? false)) {
      return 'This inspection is ${request.status.label.toLowerCase()} and can’t be changed that way.';
    }
    final upcoming = request.displayTime.isAfter(now);
    switch ((actor, to)) {
      case (InspectionActor.agent, InspectionStatus.completed):
        if (upcoming) {
          return 'You can mark an inspection completed once its time has passed.';
        }
      case (InspectionActor.agent, InspectionStatus.accepted):
        if (!upcoming) {
          return 'This time has already passed. Suggest a new time instead.';
        }
      case (InspectionActor.customer, InspectionStatus.accepted):
        if (request.proposedFor == null || !request.proposedFor!.isAfter(now)) {
          return 'The proposed time has passed. Ask the agent for another time.';
        }
      case (InspectionActor.customer, InspectionStatus.cancelled):
        if (!upcoming) return 'Past inspections can’t be cancelled.';
      default:
        break;
    }
    return null;
  }

  static bool canMove(
    InspectionRequest r,
    InspectionStatus to,
    InspectionActor actor, {
    required DateTime now,
  }) => refusal(r, to, actor, now: now) == null;

  /// Throws a [ValidationFailure] when the move isn't allowed.
  static void ensure(
    InspectionRequest r,
    InspectionStatus to,
    InspectionActor actor, {
    required DateTime now,
  }) {
    final reason = refusal(r, to, actor, now: now);
    if (reason != null) throw ValidationFailure(reason);
  }

  /// Moves offered in the UI, in display order.
  static List<InspectionStatus> actionsFor(
    InspectionRequest r,
    InspectionActor actor, {
    required DateTime now,
  }) => [
    for (final s in const [
      InspectionStatus.accepted,
      InspectionStatus.rescheduled,
      InspectionStatus.declined,
      InspectionStatus.completed,
      InspectionStatus.cancelled,
    ])
      if (canMove(r, s, actor, now: now)) s,
  ];

  /// Times already taken at a property: active requests and proposals.
  static Set<DateTime> bookedSlots(
    Iterable<InspectionRequest> all,
    String propertyId, {
    String? excludeId,
  }) => {
    for (final i in all)
      if (i.propertyId == propertyId && i.status.isActive && i.id != excludeId)
        i.displayTime,
  };

  static String? validateNote(String? note) =>
      (note?.trim().length ?? 0) > maxNoteLength
      ? 'Keep the note under $maxNoteLength characters'
      : null;
}
