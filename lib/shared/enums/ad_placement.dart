import 'package:json_annotation/json_annotation.dart';

/// Where an advertisement can appear in the customer app. Every placement
/// listed here is rendered by `AdSlot`.
enum AdPlacement {
  @JsonValue('home_banner')
  homeBanner('Home page banner', 'Shown below the search on the home page'),
  @JsonValue('explore_top')
  exploreTop('Explore results', 'Shown above the property results');

  const AdPlacement(this.label, this.description);
  final String label;
  final String description;

  String get dbValue => switch (this) {
    homeBanner => 'home_banner',
    exploreTop => 'explore_top',
  };
}
