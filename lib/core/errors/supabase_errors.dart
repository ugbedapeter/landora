import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/app_logger.dart';
import 'failure.dart';

/// Runs a Supabase data call and maps errors to [Failure]s, so screens
/// never see raw PostgREST or storage exceptions.
Future<T> guardSupabase<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on Failure {
    rethrow;
  } on PostgrestException catch (e) {
    AppLogger.warning('Postgrest ${e.code}: ${e.message}');
    throw switch (e.code) {
      'PGRST116' => const NotFoundFailure(),
      // Row-level security or privilege rejection.
      '42501' => const AuthFailure(
        'You don’t have permission to do that.',
        code: 'forbidden',
      ),
      // Raised by Landora's database rules (e.g. listing status triggers);
      // these messages are written to be shown to users.
      'P0001' || '22023' => ValidationFailure(e.message),
      'P0002' => NotFoundFailure(e.message),
      '23505' => const ValidationFailure('That already exists.'),
      _ => const UnexpectedFailure(),
    };
  } on StorageException catch (e) {
    AppLogger.warning('Storage ${e.statusCode}: ${e.message}');
    throw const UnexpectedFailure('The upload failed. Please try again.');
  } on TimeoutException {
    throw const NetworkFailure();
  } catch (e) {
    final text = e.toString();
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('XMLHttpRequest')) {
      throw const NetworkFailure();
    }
    AppLogger.warning('Unexpected backend error: $text');
    throw const UnexpectedFailure();
  }
}
