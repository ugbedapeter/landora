import 'package:json_annotation/json_annotation.dart';
import 'package:material_ui/material_ui.dart';

/// Marketplace property categories.
///
/// Each category declares which specification fields apply, so forms,
/// filters and detail pages show only relevant fields.
enum PropertyCategory {
  @JsonValue('house')
  house(
    'Houses',
    'House',
    Icons.house_outlined,
    hasBedrooms: true,
    hasBathrooms: true,
    hasLandSize: true,
  ),
  @JsonValue('apartment')
  apartment(
    'Apartments',
    'Apartment',
    Icons.apartment_rounded,
    hasBedrooms: true,
    hasBathrooms: true,
  ),
  @JsonValue('land')
  land(
    'Land',
    'Land',
    Icons.landscape_outlined,
    hasFloorArea: false,
    hasParking: false,
    hasToilets: false,
    hasLandSize: true,
    landSizeRequired: true,
  ),
  @JsonValue('commercial')
  commercial(
    'Commercial',
    'Commercial property',
    Icons.storefront_outlined,
    hasLandSize: true,
  ),
  @JsonValue('office')
  office('Office spaces', 'Office space', Icons.business_outlined),
  @JsonValue('shortlet')
  shortlet(
    'Short lets',
    'Short let',
    Icons.king_bed_outlined,
    hasBedrooms: true,
    hasBathrooms: true,
  ),
  @JsonValue('warehouse')
  warehouse(
    'Warehouses',
    'Warehouse',
    Icons.warehouse_outlined,
    hasLandSize: true,
  ),
  @JsonValue('other')
  other(
    'Other',
    'Other property',
    Icons.home_work_outlined,
    hasBedrooms: true,
    hasBathrooms: true,
    hasLandSize: true,
    bedroomsRequired: false,
  );

  const PropertyCategory(
    this.pluralLabel,
    this.label,
    this.icon, {
    this.hasBedrooms = false,
    this.hasBathrooms = false,
    this.hasToilets = true,
    this.hasParking = true,
    this.hasFloorArea = true,
    this.hasLandSize = false,
    this.landSizeRequired = false,
    bool? bedroomsRequired,
  }) : bedroomsRequired = bedroomsRequired ?? hasBedrooms;

  final String pluralLabel;
  final String label;
  final IconData icon;

  final bool hasBedrooms;
  final bool hasBathrooms;
  final bool hasToilets;
  final bool hasParking;

  /// Built/floor area in m².
  final bool hasFloorArea;
  final bool hasLandSize;
  final bool landSizeRequired;
  final bool bedroomsRequired;

  static PropertyCategory? tryParse(String? name) =>
      PropertyCategory.values.where((c) => c.name == name).firstOrNull;
}
