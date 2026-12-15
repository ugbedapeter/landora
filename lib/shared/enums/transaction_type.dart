import 'package:json_annotation/json_annotation.dart';

enum TransactionType {
  @JsonValue('sale')
  sale('For sale', 'Buy', null),
  @JsonValue('rent')
  rent('For rent', 'Rent', 'year'),
  @JsonValue('shortlet')
  shortlet('Short let', 'Short let', 'night'),
  @JsonValue('lease')
  lease('Lease', 'Lease', 'year');

  const TransactionType(this.label, this.shortLabel, this.pricePeriod);

  /// Full label, used on cards and in forms ("For sale").
  final String label;

  /// Compact label for tab selectors ("Buy").
  final String shortLabel;

  /// Billing period appended to price, e.g. "/ year". Null for outright sale.
  final String? pricePeriod;

  /// Kept for readability at call sites that show a badge.
  String get badge => label;

  static TransactionType? tryParse(String? name) =>
      TransactionType.values.where((t) => t.name == name).firstOrNull;
}
