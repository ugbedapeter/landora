import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/authentication/providers/auth_providers.dart';
import 'demo/demo_store.dart';

/// True when Supabase credentials are absent and repositories should use
/// the in-memory [DemoStore].
final useDemoBackendProvider = Provider<bool>(
  (ref) => !ref.watch(appConfigProvider).isSupabaseConfigured,
);

/// The shared in-memory store behind every demo repository.
final demoStoreProvider = Provider<DemoStore>((ref) => DemoStore());

/// The Supabase client. Only read when [useDemoBackendProvider] is false;
/// it uses the public anon key — never a service-role key.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
