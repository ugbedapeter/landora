/// Route names (for `goNamed`) and paths. Keep both in one place so links
/// and guards never drift apart.
abstract final class RouteNames {
  static const splash = 'splash';
  static const onboarding = 'onboarding';
  static const welcome = 'welcome';
  static const login = 'login';
  static const register = 'register';
  static const forgotPassword = 'forgot-password';
  static const resetPassword = 'reset-password';
  static const verifyEmail = 'verify-email';

  // Customer app tabs.
  static const home = 'home';
  static const properties = 'properties';
  static const saved = 'saved';
  static const messages = 'messages';
  static const account = 'account';
  static const accountProfile = 'account-profile';
  static const accountSettings = 'account-settings';
  static const accountInspections = 'account-inspections';
  static const accountAdverts = 'account-adverts';

  // Full-screen public pages.
  static const propertyDetails = 'property-details';
  static const agentProfile = 'agent-profile';
  static const chat = 'chat';
  static const notifications = 'notifications';

  // Information pages (public).
  static const about = 'about';
  static const helpCentre = 'help-centre';
  static const contact = 'contact';
  static const safetyTips = 'safety-tips';
  static const terms = 'terms';
  static const privacy = 'privacy';
  static const unsubscribe = 'unsubscribe';

  // Agent area.
  static const agentDashboard = 'agent-dashboard';
  static const agentListings = 'agent-listings';
  static const agentNewListing = 'agent-new-listing';
  static const agentEditListing = 'agent-edit-listing';
  static const agentMessages = 'agent-messages';
  static const agentInspections = 'agent-inspections';
  static const agentPromotions = 'agent-promotions';
  static const agentVerification = 'agent-verification';
  static const agentProfileEdit = 'agent-profile-edit';

  static const adminLogin = 'admin-login';
  static const adminDashboard = 'admin-dashboard';
  static const adminUsers = 'admin-users';
  static const adminAgents = 'admin-agents';
  static const adminProperties = 'admin-properties';
  static const adminVerification = 'admin-verification';
  static const adminSubscriptions = 'admin-subscriptions';
  static const adminAds = 'admin-ads';
  static const adminAnnouncements = 'admin-announcements';
  static const adminPaidRequests = 'admin-paid-requests';
  static const adminContentReports = 'admin-content-reports';
  static const adminReports = 'admin-reports';
  static const adminSettings = 'admin-settings';
}

abstract final class RoutePaths {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const forgotPassword = '/auth/forgot-password';
  static const resetPassword = '/auth/reset-password';
  static const verifyEmail = '/auth/verify-email';

  static const home = '/';
  static const properties = '/properties';
  static const saved = '/saved';
  static const messages = '/messages';
  static const account = '/account';
  static const accountProfile = '/account/profile';
  static const accountSettings = '/account/settings';
  static const accountInspections = '/account/inspections';
  static const accountAdverts = '/account/adverts';

  static const propertyDetails = '/property/:id';
  static const agentProfile = '/agents/:id';
  static const chatPattern = '/chat/:id';
  static const notifications = '/notifications';

  static const about = '/about';
  static const helpCentre = '/help';
  static const contact = '/contact';
  static const safetyTips = '/safety';
  static const terms = '/terms';
  static const privacy = '/privacy';
  static const unsubscribe = '/unsubscribe';

  static const agentArea = '/agent';
  static const agentDashboard = '/agent';
  static const agentListings = '/agent/listings';
  static const agentNewListing = '/agent/listings/new';
  static const agentMessages = '/agent/messages';
  static const agentInspections = '/agent/inspections';
  static const agentPromotions = '/agent/promotions';
  static const agentVerification = '/agent/verification';
  static const agentProfileEdit = '/agent/profile';

  static const adminLogin = '/admin/login';
  static const adminDashboard = '/admin';
  static const adminUsers = '/admin/users';
  static const adminAgents = '/admin/agents';
  static const adminProperties = '/admin/properties';
  static const adminVerification = '/admin/verification';
  static const adminSubscriptions = '/admin/subscriptions';
  static const adminAds = '/admin/ads';
  static const adminAnnouncements = '/admin/announcements';
  static const adminPaidRequests = '/admin/paid-requests';
  static const adminContentReports = '/admin/flagged';
  static const adminReports = '/admin/reports';
  static const adminSettings = '/admin/settings';

  static String property(String id) => '/property/$id';
  static String agent(String id) => '/agents/$id';
  static String editListing(String id) => '/agent/listings/$id/edit';
  static String chat(String id) => '/chat/$id';
}
