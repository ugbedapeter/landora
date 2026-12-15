import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/app_config.dart';
import '../../../shared/data/backend_providers.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/user_account.dart';
import '../data/repositories/mock_auth_repository.dart';
import '../data/repositories/supabase_auth_repository.dart';
import '../domain/repositories/auth_repository.dart';

/// Overridden at startup with the active configuration.
final appConfigProvider = Provider<AppConfig>(
  (ref) => const AppConfig(flavor: AppFlavor.customer),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.isSupabaseConfigured) {
    final store = ref.watch(demoStoreProvider);
    return MockAuthRepository(
      isSuspended: store.isSuspended,
      onVerified: (u) => store.accounts[u.id] = UserAccount(
        id: u.id,
        fullName: u.fullName,
        email: u.email,
        phone: u.phone,
        role: u.role,
        createdAt: DateTime.now(),
      ),
    );
  }
  return SupabaseAuthRepository(
    Supabase.instance.client,
    redirectUrl: config.authRedirectUrl,
  );
});

/// Whether auth runs against the in-memory demo backend.
final isDemoAuthProvider = Provider<bool>(
  (ref) => ref.watch(authRepositoryProvider) is MockAuthRepository,
);

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// The signed-in user, or null for guests and while loading.
final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authStateProvider).value,
);

/// Set when the user picks "Continue as guest" on the welcome screen.
final guestModeProvider = NotifierProvider<GuestModeController, bool>(
  GuestModeController.new,
);

class GuestModeController extends Notifier<bool> {
  @override
  bool build() => false;

  void enable() => state = true;
}
