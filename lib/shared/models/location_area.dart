/// A homepage shortcut to an area, e.g. Lekki (Lagos).
class LocationArea {
  const LocationArea({
    required this.id,
    required this.name,
    required this.state,
    required this.imageUrl,
  });

  final String id;
  final String name;
  final String state;
  final String imageUrl;
}
