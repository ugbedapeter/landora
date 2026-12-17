/// Kinds of email a user can turn off. Account and security emails (the
/// welcome email, suspension notices, password and sign-in codes) are
/// always sent. Mirrors the `email_preferences` table.
enum EmailCategory {
  messages(
    'New messages',
    'When someone messages you and you haven’t read it after 10 minutes',
  ),
  inspections(
    'Inspections',
    'Requests, confirmations and changes to inspections',
  ),
  listings(
    'Listings and verification',
    'When your listings go live or need changes, and verification updates',
  ),
  billing(
    'Payments and plans',
    'Subscription reminders, and promotion and advert approvals',
  );

  const EmailCategory(this.label, this.description);

  final String label;
  final String description;

  /// The categories that apply to a customer or an agent.
  static List<EmailCategory> forRole({required bool isAgent}) =>
      isAgent ? values : const [messages, inspections, billing];
}

/// Which emails a user wants. Everything is on until they change it.
class EmailPreferences {
  const EmailPreferences({
    this.messages = true,
    this.inspections = true,
    this.listings = true,
    this.billing = true,
  });

  factory EmailPreferences.fromJson(Map<String, dynamic> json) =>
      EmailPreferences(
        messages: json['messages'] as bool? ?? true,
        inspections: json['inspections'] as bool? ?? true,
        listings: json['listings'] as bool? ?? true,
        billing: json['billing'] as bool? ?? true,
      );

  final bool messages;
  final bool inspections;
  final bool listings;
  final bool billing;

  bool isOn(EmailCategory c) => switch (c) {
    EmailCategory.messages => messages,
    EmailCategory.inspections => inspections,
    EmailCategory.listings => listings,
    EmailCategory.billing => billing,
  };

  EmailPreferences withCategory(EmailCategory c, bool on) => EmailPreferences(
    messages: c == EmailCategory.messages ? on : messages,
    inspections: c == EmailCategory.inspections ? on : inspections,
    listings: c == EmailCategory.listings ? on : listings,
    billing: c == EmailCategory.billing ? on : billing,
  );

  /// Turns off [category], or every category when it is null.
  EmailPreferences without(EmailCategory? category) => category == null
      ? const EmailPreferences(
          messages: false,
          inspections: false,
          listings: false,
          billing: false,
        )
      : withCategory(category, false);

  Map<String, dynamic> toJson() => {
    'messages': messages,
    'inspections': inspections,
    'listings': listings,
    'billing': billing,
  };

  @override
  bool operator ==(Object other) =>
      other is EmailPreferences &&
      other.messages == messages &&
      other.inspections == inspections &&
      other.listings == listings &&
      other.billing == billing;

  @override
  int get hashCode => Object.hash(messages, inspections, listings, billing);
}

/// The link in an email footer: `<user id>.<category or "all">.<signature>`.
/// The server checks the signature; the app only reads which emails it
/// stops, to say so before the user confirms.
class UnsubscribeLink {
  const UnsubscribeLink._(this.token, this.userId, this.category);

  final String token;
  final String userId;

  /// Null means every optional email.
  final EmailCategory? category;

  /// A user id (a UUID on Supabase; simpler ids in the demo backend).
  static final _userId = RegExp(r'^[A-Za-z0-9-]{1,64}$');

  /// Null when [token] isn't a well-formed link.
  static UnsubscribeLink? parse(String? token) {
    final parts = (token ?? '').trim().split('.');
    if (parts.length != 3 || !_userId.hasMatch(parts[0]) || parts[2].isEmpty) {
      return null;
    }
    final clean = token!.trim();
    if (parts[1] == 'all') return UnsubscribeLink._(clean, parts[0], null);
    final category = EmailCategory.values
        .where((c) => c.name == parts[1])
        .firstOrNull;
    if (category == null) return null;
    return UnsubscribeLink._(clean, parts[0], category);
  }

  /// "message emails", "all optional emails".
  String get description => switch (category) {
    null => 'all optional emails',
    EmailCategory.messages => 'new message emails',
    EmailCategory.inspections => 'inspection emails',
    EmailCategory.listings => 'listing and verification emails',
    EmailCategory.billing => 'payment and plan emails',
  };
}

/// Email preferences, stored per user. Emails themselves are sent by the
/// backend (the `emails` Edge Function through Resend).
abstract interface class EmailPreferencesRepository {
  Future<EmailPreferences> load(String userId);

  Future<void> save(String userId, EmailPreferences preferences);

  /// Applies an unsubscribe link from an email. Works signed out.
  Future<void> unsubscribe(UnsubscribeLink link);
}
