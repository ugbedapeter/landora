import 'package:json_annotation/json_annotation.dart';
import 'package:material_ui/material_ui.dart';

/// Categories in the notification centre (`notifications.type`).
enum NotificationType {
  @JsonValue('message')
  message('Messages', Icons.chat_bubble_outline_rounded),
  @JsonValue('listing')
  listing('Listings', Icons.home_work_outlined),
  @JsonValue('inspection')
  inspection('Inspections', Icons.event_available_outlined),
  @JsonValue('verification')
  verification('Verification', Icons.verified_outlined),
  @JsonValue('subscription')
  subscription('Subscription', Icons.workspace_premium_outlined),
  @JsonValue('system')
  system('Landora', Icons.campaign_outlined);

  const NotificationType(this.label, this.icon);
  final String label;
  final IconData icon;
}
