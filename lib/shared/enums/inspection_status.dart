import 'package:json_annotation/json_annotation.dart';

/// Lifecycle of an inspection request. Allowed moves are defined in
/// `InspectionRules` and enforced again by the database.
enum InspectionStatus {
  /// Requested by the customer, waiting for the agent.
  @JsonValue('pending')
  pending('Pending'),

  /// The agent accepted the requested (or agreed) time.
  @JsonValue('accepted')
  accepted('Accepted'),

  /// The agent declined the request.
  @JsonValue('declined')
  declined('Declined'),

  /// The agent proposed another time; waiting for the customer.
  @JsonValue('rescheduled')
  rescheduled('New time proposed'),

  @JsonValue('completed')
  completed('Completed'),

  @JsonValue('cancelled')
  cancelled('Cancelled');

  const InspectionStatus(this.label);
  final String label;

  /// Still in play: counts towards booked slots and blocks duplicates.
  bool get isActive =>
      this == pending || this == accepted || this == rescheduled;

  bool get isClosed => !isActive;

  String get dbValue => switch (this) {
    pending => 'pending',
    accepted => 'accepted',
    declined => 'declined',
    rescheduled => 'rescheduled',
    completed => 'completed',
    cancelled => 'cancelled',
  };
}

/// Who is acting on an inspection.
enum InspectionActor { customer, agent }
