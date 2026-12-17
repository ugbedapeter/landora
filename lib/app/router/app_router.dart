import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/admin/presentation/admin_shell.dart';
import '../../features/admin/presentation/screens/admin_announcements_screen.dart';
import '../../features/admin/presentation/screens/admin_config_screens.dart';
import '../../features/admin/presentation/screens/admin_overview_screen.dart';
import '../../features/admin/presentation/screens/admin_people_screens.dart';
import '../../features/admin/presentation/screens/admin_properties_screen.dart';
import '../../features/admin/presentation/screens/admin_verification_screens.dart';
import '../../features/agent/presentation/agent_shell.dart';
import '../../features/agent/presentation/screens/agent_dashboard_screen.dart';
import '../../features/agent/presentation/screens/agent_profile_edit_screen.dart';
import '../../features/agent/presentation/screens/agent_public_profile_screen.dart';
import '../../features/admin/presentation/screens/admin_login_screen.dart';
import '../../features/authentication/presentation/screens/forgot_password_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/authentication/presentation/screens/reset_password_screen.dart';
import '../../features/authentication/presentation/screens/verify_email_screen.dart';
import '../../features/authentication/providers/auth_providers.dart';
import '../../features/customer/presentation/screens/account_screen.dart';
import '../../features/customer/presentation/screens/account_settings_screen.dart';
import '../../features/customer/presentation/screens/customer_profile_screen.dart';
import '../../features/favourites/presentation/screens/favourites_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/inspections/presentation/screens/inspections_screens.dart';
import '../../features/listings/presentation/screens/agent_listings_screen.dart';
import '../../features/promotions/presentation/screens/adverts_screen.dart';
import '../../features/promotions/presentation/screens/agent_promotions_screen.dart';
import '../../features/promotions/presentation/screens/admin_paid_requests_screen.dart';
import '../../features/listings/presentation/screens/listing_editor_screen.dart';
import '../../features/messaging/presentation/screens/messages_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/welcome_screen.dart';
import '../../features/properties/domain/explore_home_location.dart';
import '../../features/properties/domain/entities/property_search_query.dart';
import '../../features/properties/presentation/screens/property_details_screen.dart';
import '../../features/properties/presentation/screens/property_listing_screen.dart';
import '../../features/properties/providers/property_providers.dart';
import '../../features/verification/presentation/screens/agent_verification_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../shared/enums/listing_status.dart';
import '../../shared/enums/user_role.dart';
import '../shell/app_shell.dart';
import 'route_guards.dart';
import 'route_names.dart';
import '../../features/info/presentation/screens/about_screen.dart';
import '../../features/info/presentation/screens/contact_screen.dart';
import '../../features/info/presentation/screens/help_centre_screen.dart';
import '../../features/info/presentation/screens/legal_screens.dart';
import '../../features/info/presentation/screens/safety_tips_screen.dart';
import '../../features/notifications/presentation/screens/unsubscribe_screen.dart';
import '../../features/reports/presentation/screens/admin_content_reports_screen.dart';

/// Rebuilds redirects whenever auth state changes.
class _AuthRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

bool _isResolved(AsyncValue<Object?> v) => v.hasValue || v.hasError;

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authStateProvider, (_, _) => refresh.ping());

  // Pushed pages (property details, agent profiles) update the browser URL.
  GoRouter.optionURLReflectsImperativeAPIs = true;

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    // Web visitors land on the marketplace; apps open with splash/onboarding.
    initialLocation: kIsWeb ? RoutePaths.home : RoutePaths.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      return RouteGuards.customer(
        uri: state.uri,
        authResolved: _isResolved(auth),
        user: auth.value,
      );
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: RouteNames.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RoutePaths.welcome,
        name: RouteNames.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: RouteNames.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.register,
        name: RouteNames.register,
        builder: (_, state) => RegisterScreen(
          // Only public roles can be preselected; anything else is ignored.
          initialRole: state.uri.queryParameters['role'] == UserRole.agent.name
              ? UserRole.agent
              : UserRole.customer,
        ),
      ),
      GoRoute(
        path: RoutePaths.forgotPassword,
        name: RouteNames.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.resetPassword,
        name: RouteNames.resetPassword,
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: RoutePaths.verifyEmail,
        name: RouteNames.verifyEmail,
        builder: (_, state) =>
            VerifyEmailScreen(email: state.uri.queryParameters['email'] ?? ''),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.home,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.properties,
                name: RouteNames.properties,
                // Opens on the user's own location once per sign-in.
                redirect: (_, state) {
                  final user = ref.read(currentUserProvider);
                  if (user == null) return null;
                  final applied = ref.read(exploreHomeAppliedProvider);
                  final target = ExploreHomeLocation.redirect(
                    uri: state.uri,
                    user: user,
                    alreadyApplied: applied == user.id,
                  );
                  if (applied != user.id) {
                    ref
                        .read(exploreHomeAppliedProvider.notifier)
                        .markApplied(user.id);
                  }
                  return target?.toString();
                },
                builder: (_, state) => PropertyListingScreen(
                  query: PropertySearchQuery.fromQueryParameters(
                    state.uri.queryParameters,
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.saved,
                name: RouteNames.saved,
                builder: (_, _) => const FavouritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.messages,
                name: RouteNames.messages,
                builder: (_, _) => const MessagesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.account,
                name: RouteNames.account,
                builder: (_, _) => const AccountScreen(),
                routes: [
                  GoRoute(
                    path: 'profile',
                    name: RouteNames.accountProfile,
                    builder: (_, _) => const CustomerProfileScreen(),
                  ),
                  GoRoute(
                    path: 'settings',
                    name: RouteNames.accountSettings,
                    builder: (_, _) => const AccountSettingsScreen(),
                  ),
                  GoRoute(
                    path: 'inspections',
                    name: RouteNames.accountInspections,
                    builder: (_, _) => const MyInspectionsScreen(),
                  ),
                  GoRoute(
                    path: 'adverts',
                    name: RouteNames.accountAdverts,
                    builder: (_, _) => const AdvertsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // Public detail pages open above the tabs.
      GoRoute(
        path: RoutePaths.propertyDetails,
        name: RouteNames.propertyDetails,
        builder: (_, state) =>
            PropertyDetailsScreen(propertyId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.agentProfile,
        name: RouteNames.agentProfile,
        builder: (_, state) =>
            AgentPublicProfileScreen(agentId: state.pathParameters['id']!),
      ),

      // Signed-in pages shared by customers and agents.
      GoRoute(
        path: RoutePaths.chatPattern,
        name: RouteNames.chat,
        builder: (_, state) =>
            ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: RouteNames.notifications,
        builder: (_, _) => const NotificationsScreen(),
      ),

      // Information pages: public, opened over whatever is showing.
      GoRoute(
        path: RoutePaths.about,
        name: RouteNames.about,
        builder: (_, _) => const AboutScreen(),
      ),
      GoRoute(
        path: RoutePaths.helpCentre,
        name: RouteNames.helpCentre,
        builder: (_, _) => const HelpCentreScreen(),
      ),
      GoRoute(
        path: RoutePaths.contact,
        name: RouteNames.contact,
        builder: (_, _) => const ContactScreen(),
      ),
      GoRoute(
        path: RoutePaths.safetyTips,
        name: RouteNames.safetyTips,
        builder: (_, _) => const SafetyTipsScreen(),
      ),
      GoRoute(
        path: RoutePaths.terms,
        name: RouteNames.terms,
        builder: (_, _) => const TermsScreen(),
      ),
      GoRoute(
        path: RoutePaths.privacy,
        name: RouteNames.privacy,
        builder: (_, _) => const PrivacyScreen(),
      ),
      // From email footers; works signed out.
      GoRoute(
        path: RoutePaths.unsubscribe,
        name: RouteNames.unsubscribe,
        builder: (_, state) =>
            UnsubscribeScreen(token: state.uri.queryParameters['u']),
      ),

      // Agent workspace (guarded: agents only).
      ShellRoute(
        builder: (_, state, child) =>
            AgentShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: RoutePaths.agentDashboard,
            name: RouteNames.agentDashboard,
            builder: (_, _) => const AgentDashboardScreen(),
            routes: [
              GoRoute(
                path: 'listings',
                name: RouteNames.agentListings,
                builder: (_, _) => const AgentListingsScreen(),
                routes: [
                  // The editor is full screen, above the agent navigation.
                  GoRoute(
                    path: 'new',
                    name: RouteNames.agentNewListing,
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, _) => const ListingEditorScreen(),
                  ),
                  GoRoute(
                    path: ':id/edit',
                    name: RouteNames.agentEditListing,
                    parentNavigatorKey: _rootNavigatorKey,
                    builder: (_, state) => ListingEditorScreen(
                      listingId: state.pathParameters['id'],
                      initialStep: state.extra is int ? state.extra! as int : 0,
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'messages',
                name: RouteNames.agentMessages,
                builder: (_, _) => const AgentMessagesScreen(),
              ),
              GoRoute(
                path: 'inspections',
                name: RouteNames.agentInspections,
                builder: (_, _) => const AgentInspectionsScreen(),
              ),
              GoRoute(
                path: 'promotions',
                name: RouteNames.agentPromotions,
                builder: (_, _) => const AgentPromotionsScreen(),
              ),
              GoRoute(
                path: 'verification',
                name: RouteNames.agentVerification,
                builder: (_, _) => const AgentVerificationScreen(),
              ),
              GoRoute(
                path: 'profile',
                name: RouteNames.agentProfileEdit,
                builder: (_, _) => const AgentProfileEditScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => _NotFoundScreen(path: state.uri.path),
  );

  final recovery = ref
      .read(authRepositoryProvider)
      .passwordRecoveryEvents
      .listen((_) => router.goNamed(RouteNames.resetPassword));

  ref.onDispose(() {
    recovery.cancel();
    router.dispose();
    refresh.dispose();
  });
  return router;
});

/// Router for the separate admin console entry point (`main_admin.dart`).
final adminRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.listen(authStateProvider, (_, _) => refresh.ping());

  final router = GoRouter(
    initialLocation: RoutePaths.adminDashboard,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      return RouteGuards.admin(
        uri: state.uri,
        authResolved: _isResolved(auth),
        user: auth.value,
      );
    },
    routes: [
      GoRoute(
        path: RoutePaths.adminLogin,
        name: RouteNames.adminLogin,
        builder: (_, _) => const AdminLoginScreen(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            AdminShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: RoutePaths.adminDashboard,
            name: RouteNames.adminDashboard,
            builder: (_, _) => const AdminOverviewScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminUsers,
            name: RouteNames.adminUsers,
            builder: (_, _) => const AdminUsersScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminAgents,
            name: RouteNames.adminAgents,
            builder: (_, _) => const AdminAgentsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminProperties,
            name: RouteNames.adminProperties,
            builder: (_, state) => AdminPropertiesScreen(
              key: ValueKey(state.uri.query),
              initialStatus: ListingStatus.values
                  .where(
                    (s) => s.dbValue == state.uri.queryParameters['status'],
                  )
                  .firstOrNull,
            ),
          ),
          GoRoute(
            path: RoutePaths.adminVerification,
            name: RouteNames.adminVerification,
            builder: (_, _) => const AdminVerificationScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminSubscriptions,
            name: RouteNames.adminSubscriptions,
            builder: (_, _) => const AdminSubscriptionsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminAds,
            name: RouteNames.adminAds,
            builder: (_, _) => const AdminAdsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminAnnouncements,
            name: RouteNames.adminAnnouncements,
            builder: (_, _) => const AdminAnnouncementsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminPaidRequests,
            name: RouteNames.adminPaidRequests,
            builder: (_, _) => const AdminPaidRequestsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminContentReports,
            name: RouteNames.adminContentReports,
            builder: (_, _) => const AdminContentReportsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminReports,
            name: RouteNames.adminReports,
            builder: (_, _) => const AdminReportsScreen(),
          ),
          GoRoute(
            path: RoutePaths.adminSettings,
            name: RouteNames.adminSettings,
            builder: (_, _) => const AdminSettingsScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (_, state) => _NotFoundScreen(path: state.uri.path),
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Page not found',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text('We couldn’t find “$path”.', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(RoutePaths.home),
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
