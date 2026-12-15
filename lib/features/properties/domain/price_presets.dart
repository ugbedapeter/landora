import '../../../shared/enums/transaction_type.dart';

/// Budget steps per transaction type, in naira, reflecting typical
/// Nigerian price ranges. Used by the hero search and price filters.
List<double> pricePresets(TransactionType? t) => switch (t) {
  TransactionType.sale => [10e6, 30e6, 75e6, 150e6, 300e6, 600e6, 1.5e9],
  TransactionType.rent => [500e3, 1e6, 1.5e6, 3e6, 6e6, 12e6, 25e6],
  TransactionType.lease => [2e6, 5e6, 15e6, 40e6, 80e6],
  TransactionType.shortlet => [30e3, 50e3, 100e3, 200e3, 400e3],
  null => [500e3, 1e6, 5e6, 10e6, 30e6, 75e6, 150e6, 300e6, 1e9],
};
