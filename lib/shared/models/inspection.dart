import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/inspection_status.dart';

part 'inspection.freezed.dart';
part 'inspection.g.dart';

/// A request to view a property in person (`inspections` table).
///
/// [scheduledFor] is the requested time, or the agreed time once accepted.
/// When the agent proposes another time it is held in [proposedFor] until
/// the customer accepts it.
@freezed
abstract class InspectionRequest with _$InspectionRequest {
  const InspectionRequest._();

  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory InspectionRequest({
    required String id,
    required String propertyId,
    required String agentId,
    required String customerId,
    required String customerName,
    required DateTime scheduledFor,
    required DateTime createdAt,
    @Default(InspectionStatus.pending) InspectionStatus status,
    String? customerPhone,
    String? note,
    String? propertyTitle,
    DateTime? proposedFor,
    String? responseNote,
    DateTime? updatedAt,
  }) = _InspectionRequest;

  factory InspectionRequest.fromJson(Map<String, dynamic> json) =>
      _$InspectionRequestFromJson(json);

  /// The time that matters right now: the proposal while one is open.
  DateTime get displayTime =>
      status == InspectionStatus.rescheduled && proposedFor != null
      ? proposedFor!
      : scheduledFor;
}
