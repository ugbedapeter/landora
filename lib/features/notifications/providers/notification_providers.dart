import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/app_notification.dart';
import '../../authentication/providers/auth_providers.dart';
import '../data/email_preferences_repositories.dart';
import '../data/notification_repositories.dart';
import '../domain/email_preferences.dart';
import '../domain/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (ref.watch(useDemoBackendProvider)) {
    return DemoNotificationRepository(ref.watch(demoStoreProvider));
  }
  return SupabaseNotificationRepository(ref.watch(supabaseClientProvider));
});

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return Stream.value(const []);
    return ref.watch(notificationRepositoryProvider).watch(user.id);
  },
);

final unreadNotificationsProvider = Provider.autoDispose<int>(
  (ref) =>
      ref.watch(notificationsProvider).value?.where((n) => !n.isRead).length ??
      0,
);

final emailPreferencesRepositoryProvider = Provider<EmailPreferencesRepository>(
  (ref) {
    if (ref.watch(useDemoBackendProvider)) {
      return DemoEmailPreferencesRepository(ref.watch(demoStoreProvider));
    }
    return SupabaseEmailPreferencesRepository(
      ref.watch(supabaseClientProvider),
    );
  },
);

/// The signed-in user's email preferences (null when signed out).
final emailPreferencesProvider = FutureProvider.autoDispose<EmailPreferences?>((
  ref,
) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(emailPreferencesRepositoryProvider).load(user.id);
});
