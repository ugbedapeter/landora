import 'package:material_ui/material_ui.dart';

import '../../../../shared/enums/property_category.dart';

enum AmenityGroup {
  essentials('Essentials'),
  security('Security'),
  comfort('Comfort & lifestyle'),
  building('Building & estate'),
  work('Work & business');

  const AmenityGroup(this.label);
  final String label;
}

/// A listing feature. IDs are stored in `properties.amenities` (text[])
/// and must stay stable once used.
class Amenity {
  const Amenity(this.id, this.label, this.icon, this.group, {this.categories});

  final String id;
  final String label;
  final IconData icon;
  final AmenityGroup group;

  /// Categories this amenity is relevant to. Null means all.
  final Set<PropertyCategory>? categories;

  bool appliesTo(PropertyCategory c) =>
      categories == null || categories!.contains(c);
}

const _residential = {
  PropertyCategory.house,
  PropertyCategory.apartment,
  PropertyCategory.shortlet,
  PropertyCategory.other,
};

/// Every category with a building on it.
const _built = {
  PropertyCategory.house,
  PropertyCategory.apartment,
  PropertyCategory.shortlet,
  PropertyCategory.commercial,
  PropertyCategory.office,
  PropertyCategory.warehouse,
  PropertyCategory.other,
};

/// The amenity catalogue — reference data shared by the listing form,
/// filters and the details page.
abstract final class Amenities {
  static const all = <Amenity>[
    // Essentials
    Amenity(
      'power_247',
      '24/7 power',
      Icons.bolt_outlined,
      AmenityGroup.essentials,
      categories: _built,
    ),
    Amenity(
      'generator',
      'Backup generator',
      Icons.electrical_services_outlined,
      AmenityGroup.essentials,
      categories: _built,
    ),
    Amenity(
      'inverter_solar',
      'Inverter / solar',
      Icons.solar_power_outlined,
      AmenityGroup.essentials,
      categories: _built,
    ),
    Amenity(
      'borehole',
      'Borehole / water supply',
      Icons.water_drop_outlined,
      AmenityGroup.essentials,
    ),
    Amenity(
      'prepaid_meter',
      'Prepaid meter',
      Icons.speed_outlined,
      AmenityGroup.essentials,
      categories: _built,
    ),
    Amenity(
      'wifi',
      'Wi-Fi',
      Icons.wifi_rounded,
      AmenityGroup.essentials,
      categories: _built,
    ),
    Amenity(
      'air_conditioning',
      'Air conditioning',
      Icons.ac_unit_rounded,
      AmenityGroup.essentials,
      categories: _built,
    ),
    // Security
    Amenity(
      'gated_estate',
      'Gated estate',
      Icons.fence_outlined,
      AmenityGroup.security,
    ),
    Amenity(
      'security_247',
      '24/7 security',
      Icons.shield_outlined,
      AmenityGroup.security,
    ),
    Amenity(
      'cctv',
      'CCTV',
      Icons.videocam_outlined,
      AmenityGroup.security,
      categories: _built,
    ),
    Amenity(
      'fenced',
      'Fenced',
      Icons.border_outer_rounded,
      AmenityGroup.security,
    ),
    // Comfort & lifestyle
    Amenity(
      'fitted_kitchen',
      'Fitted kitchen',
      Icons.kitchen_outlined,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'furnished',
      'Furnished',
      Icons.chair_outlined,
      AmenityGroup.comfort,
      categories: _built,
    ),
    Amenity(
      'serviced',
      'Serviced',
      Icons.cleaning_services_outlined,
      AmenityGroup.comfort,
      categories: _built,
    ),
    Amenity(
      'pool',
      'Swimming pool',
      Icons.pool_rounded,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'gym',
      'Gym',
      Icons.fitness_center_rounded,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'balcony',
      'Balcony',
      Icons.balcony_outlined,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'boys_quarters',
      'Boys’ quarters',
      Icons.cottage_outlined,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'ensuite',
      'All rooms en suite',
      Icons.bathtub_outlined,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    Amenity(
      'pet_friendly',
      'Pet friendly',
      Icons.pets_outlined,
      AmenityGroup.comfort,
      categories: _residential,
    ),
    // Building & estate
    Amenity(
      'parking',
      'Dedicated parking',
      Icons.local_parking_rounded,
      AmenityGroup.building,
      categories: _built,
    ),
    Amenity(
      'elevator',
      'Elevator',
      Icons.elevator_outlined,
      AmenityGroup.building,
      categories: _built,
    ),
    Amenity(
      'tarred_road',
      'Tarred road access',
      Icons.add_road_rounded,
      AmenityGroup.building,
    ),
    Amenity(
      'drainage',
      'Good drainage',
      Icons.water_outlined,
      AmenityGroup.building,
    ),
    Amenity(
      'c_of_o',
      'Certificate of Occupancy',
      Icons.verified_outlined,
      AmenityGroup.building,
    ),
    Amenity(
      'governors_consent',
      'Governor’s consent',
      Icons.gavel_rounded,
      AmenityGroup.building,
    ),
    Amenity(
      'dry_land',
      'Dry land',
      Icons.landscape_outlined,
      AmenityGroup.building,
      categories: {PropertyCategory.land},
    ),
    // Work & business
    Amenity(
      'loading_bay',
      'Loading bay',
      Icons.local_shipping_outlined,
      AmenityGroup.work,
      categories: {PropertyCategory.warehouse, PropertyCategory.commercial},
    ),
    Amenity(
      'conference_room',
      'Conference room',
      Icons.groups_outlined,
      AmenityGroup.work,
      categories: {PropertyCategory.office, PropertyCategory.commercial},
    ),
    Amenity(
      'reception',
      'Reception area',
      Icons.desk_outlined,
      AmenityGroup.work,
      categories: {PropertyCategory.office, PropertyCategory.commercial},
    ),
    Amenity(
      'high_ceiling',
      'High ceiling',
      Icons.height_rounded,
      AmenityGroup.work,
      categories: {PropertyCategory.warehouse},
    ),
  ];

  static final Map<String, Amenity> _byId = {for (final a in all) a.id: a};

  static Amenity? byId(String id) => _byId[id];

  static List<Amenity> forCategory(PropertyCategory c) =>
      all.where((a) => a.appliesTo(c)).toList();
}
