/// A Nigerian state (or the FCT) with its LGAs and commonly searched
/// cities/areas.
class NigerianState {
  const NigerianState({
    required this.name,
    required this.capital,
    required this.cities,
    required this.lgas,
  });

  final String name;
  final String capital;
  final List<String> cities;
  final List<String> lgas;

  bool get isFct => name == 'FCT';

  /// Label for pickers, e.g. "Lagos" or "FCT (Abuja)".
  String get displayName => isFct ? 'FCT (Abuja)' : name;

  @override
  String toString() => name;
}
