import 'package:json_annotation/json_annotation.dart';

enum ListingStatus {
  @JsonValue('draft')
  draft('Draft'),
  @JsonValue('pending_review')
  pendingReview('Pending review'),
  @JsonValue('published')
  published('Published'),
  @JsonValue('sold')
  sold('Sold'),
  @JsonValue('rented')
  rented('Rented'),
  @JsonValue('rejected')
  rejected('Rejected'),
  @JsonValue('archived')
  archived('Archived');

  const ListingStatus(this.label);
  final String label;

  /// Database value (matches the `listing_status` Postgres enum).
  String get dbValue => switch (this) {
    ListingStatus.pendingReview => 'pending_review',
    _ => name,
  };

  /// Whether an agent may edit the listing's content in this state.
  bool get isEditableByAgent => switch (this) {
    ListingStatus.draft ||
    ListingStatus.rejected ||
    ListingStatus.pendingReview ||
    ListingStatus.published ||
    ListingStatus.archived => true,
    ListingStatus.sold || ListingStatus.rented => false,
  };
}
