import 'package:json_annotation/json_annotation.dart';

enum Currency {
  @JsonValue('NGN')
  ngn('NGN', '₦', 'Nigerian naira'),
  @JsonValue('USD')
  usd('USD', r'$', 'US dollar');

  const Currency(this.code, this.symbol, this.label);
  final String code;
  final String symbol;
  final String label;
}

enum PropertySort {
  /// Promoted listings, then verified agents' listings, then the newest.
  recommended('Recommended'),
  newest('Newest first'),
  priceLowHigh('Price: low to high'),
  priceHighLow('Price: high to low');

  const PropertySort(this.label);
  final String label;
}
