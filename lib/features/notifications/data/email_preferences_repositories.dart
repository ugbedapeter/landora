import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../core/services/app_logger.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../domain/email_preferences.dart';

class DemoEmailPreferencesRepository implements EmailPreferencesRepository {
  DemoEmailPreferencesRepository(this._store);

  final DemoStore _store;

  @override
  Future<EmailPreferences> load(String userId) async {
    await _store.delay();
    final row = _store.emailPreferences[userId];
    return row == null
        ? const EmailPreferences()
        : EmailPreferences.fromJson(row);
  }

  @override
  Future<void> save(String userId, EmailPreferences preferences) async {
    await _store.delay();
    _store.emailPreferences[userId] = preferences.toJson();
  }

  /// The demo can't check signatures, so any well-formed link for a known
  /// account works.
  @override
  Future<void> unsubscribe(UnsubscribeLink link) async {
    await _store.delay();
    if (!_store.accounts.containsKey(link.userId)) {
      throw const ValidationFailure('This link is invalid.');
    }
    final current = await load(link.userId);
    _store.emailPreferences[link.userId] = current
        .without(link.category)
        .toJson();
  }
}

/// Reads and writes the user's own `email_preferences` row (RLS allows
/// only their own). A missing row means everything is on.
class SupabaseEmailPreferencesRepository implements EmailPreferencesRepository {
  SupabaseEmailPreferencesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<EmailPreferences> load(String userId) => guardSupabase(() async {
    final row = await _client
        .from('email_preferences')
        .select('messages, inspections, listings, billing')
        .eq('user_id', userId)
        .maybeSingle();
    return row == null
        ? const EmailPreferences()
        : EmailPreferences.fromJson(row);
  });

  @override
  Future<void> save(String userId, EmailPreferences preferences) =>
      guardSupabase(
        () => _client.from('email_preferences').upsert({
          'user_id': userId,
          ...preferences.toJson(),
        }, onConflict: 'user_id'),
      );

  /// Signed-out friendly: the `emails` function checks the link's
  /// signature.
  @override
  Future<void> unsubscribe(UnsubscribeLink link) => guardSupabase(() async {
    try {
      await _client.functions.invoke(
        'emails',
        body: {'action': 'unsubscribe', 'token': link.token},
      );
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['error'] as String? : null;
      if (message != null) throw ValidationFailure(message);
      AppLogger.warning('emails function: status ${e.status}, $details');
      throw const NetworkFailure();
    }
  });
}
