import 'package:json_annotation/json_annotation.dart';

enum UserRole {
  @JsonValue('customer')
  customer('Customer', 'Find, save and enquire about properties'),
  @JsonValue('agent')
  agent('Agent', 'List properties and manage enquiries'),
  @JsonValue('admin')
  admin('Administrator', 'Manage the Landora platform');

  const UserRole(this.label, this.description);

  final String label;
  final String description;

  /// Roles a user may pick when signing up. Administrators are provisioned
  /// server-side only and are never offered or accepted from the client.
  static const List<UserRole> publicRegistrationRoles = [customer, agent];

  bool get isPublicRegistrationRole => publicRegistrationRoles.contains(this);

  static UserRole fromName(String? value) => UserRole.values.firstWhere(
    (r) => r.name == value,
    orElse: () => UserRole.customer,
  );
}
