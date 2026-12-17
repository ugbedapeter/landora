/// Which application is running. The customer app and admin console share
/// the codebase but have separate entry points (`main.dart`, `main_admin.dart`).
enum AppFlavor { customer, admin }

/// Compile-time environment configuration.
///
/// Values are injected with `--dart-define` or, preferably,
/// `--dart-define-from-file=env.json` (see `env.example.json`).
///
/// Only the public anon/publishable key belongs here. The Supabase
/// service-role key must NEVER be shipped in a Flutter build — it bypasses
/// Row Level Security. Privileged operations belong in Edge Functions.
class AppConfig {
  const AppConfig({
    required this.flavor,
    this.supabaseUrl = const String.fromEnvironment('SUPABASE_URL'),
    this.supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY'),
    this.authRedirectUrl = const String.fromEnvironment(
      'AUTH_REDIRECT_URL',
      defaultValue: 'io.landora.app://auth-callback',
    ),
    this.publicSiteUrl = const String.fromEnvironment('PUBLIC_SITE_URL'),
    this.firebaseApiKey = const String.fromEnvironment('FIREBASE_API_KEY'),
    this.firebaseAppId = const String.fromEnvironment('FIREBASE_APP_ID'),
    this.firebaseSenderId = const String.fromEnvironment(
      'FIREBASE_MESSAGING_SENDER_ID',
    ),
    this.firebaseProjectId = const String.fromEnvironment(
      'FIREBASE_PROJECT_ID',
    ),
  });

  final AppFlavor flavor;
  final String supabaseUrl;
  final String supabaseAnonKey;

  /// Deep link Supabase emails (verification, password reset) return to.
  final String authRedirectUrl;

  /// Where the website is served, e.g. `https://landora.ng`. Share links
  /// point here. On the web it defaults to the page's own origin; the
  /// mobile apps need it set to copy links.
  final String publicSiteUrl;

  /// The Android app's Firebase settings, for push notifications (from
  /// the Firebase console's project settings, or google-services.json).
  /// These are public identifiers, not secrets. Without them the app runs
  /// without push notifications.
  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseSenderId;
  final String firebaseProjectId;

  bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  bool get isAdmin => flavor == AppFlavor.admin;

  /// Whether this build can receive push notifications: the customer app,
  /// with Supabase and Firebase configured. (Only Android registers.)
  bool get isPushConfigured =>
      !isAdmin &&
      isSupabaseConfigured &&
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;
}
