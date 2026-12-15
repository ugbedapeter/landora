import '../../shared/models/app_user.dart';
import 'route_names.dart';

/// Pure redirect rules, kept free of Flutter/GoRouter types so they are
/// trivially unit-testable. Return a path to redirect to, or null to allow.
abstract final class RouteGuards {
  /// Require a signed-in user.
  static const protectedPaths = {
    RoutePaths.saved,
    RoutePaths.messages,
    RoutePaths.accountProfile,
    RoutePaths.accountInspections,
    RoutePaths.notifications,
  };

  /// Signed-in-only path prefixes (`/chat/<id>`).
  static bool isProtected(String path) =>
      protectedPaths.contains(path) || path.startsWith('/chat/');

  /// The agent workspace (`/agent` and below). Note `/agents/:id` is a
  /// public profile page and is not part of it.
  static bool isAgentArea(String path) =>
      path == RoutePaths.agentArea ||
      path.startsWith('${RoutePaths.agentArea}/');

  /// Pointless once signed in.
  static const signedOutOnlyPaths = {
    RoutePaths.welcome,
    RoutePaths.login,
    RoutePaths.register,
    RoutePaths.forgotPassword,
  };

  static String? customer({
    required Uri uri,
    required bool authResolved,
    required AppUser? user,
  }) {
    // Splash decides the first destination; don't redirect until auth is known.
    if (!authResolved) return null;
    final path = uri.path;

    final agentArea = isAgentArea(path);

    if (user == null && (agentArea || isProtected(path))) {
      return Uri(
        path: RoutePaths.login,
        queryParameters: {'from': uri.toString()},
      ).toString();
    }

    // Customers (and admins, who use the separate console) can't open the
    // agent workspace. The database enforces this independently.
    if (user != null && agentArea && !user.isAgent) return RoutePaths.account;

    if (user != null && signedOutOnlyPaths.contains(path)) {
      final from = safeReturnPath(uri.queryParameters['from']);
      if (from != null) return from;
      return user.isAgent ? RoutePaths.agentDashboard : RoutePaths.home;
    }

    return null;
  }

  static String? admin({
    required Uri uri,
    required bool authResolved,
    required AppUser? user,
  }) {
    if (!authResolved) return null;
    final atLogin = uri.path == RoutePaths.adminLogin;
    final isAdmin = user?.isAdmin ?? false;
    if (!isAdmin) return atLogin ? null : RoutePaths.adminLogin;
    if (atLogin) return RoutePaths.adminDashboard;
    return null;
  }

  /// Only allow same-app relative paths as post-login destinations, to
  /// prevent open redirects (`//evil.com`, `https://...`).
  static String? safeReturnPath(String? from) {
    if (from == null || from.isEmpty) return null;
    if (!from.startsWith('/') || from.startsWith('//')) return null;
    if (signedOutOnlyPaths.contains(Uri.parse(from).path)) return null;
    return from;
  }
}
