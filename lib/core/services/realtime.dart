import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// A table to listen to, optionally narrowed to `column = value`.
typedef RealtimeSource = ({String table, String? column, Object? value});

int _channelCounter = 0;

/// A live query: emits [load] once, then again whenever Postgres reports a
/// change to one of [sources].
///
/// Realtime only reports changes to rows the user may read (it applies row-
/// level security), and [load] re-reads through RLS, so the stream never
/// shows data the user isn't allowed to see. The channel is removed when
/// the last listener cancels.
Stream<T> watchQuery<T>(
  SupabaseClient client, {
  required String name,
  required List<RealtimeSource> sources,
  required Future<T> Function() load,
}) {
  late final StreamController<T> controller;
  RealtimeChannel? channel;
  var loading = false;
  var again = false;

  Future<void> push() async {
    if (loading) {
      again = true;
      return;
    }
    loading = true;
    try {
      do {
        again = false;
        final value = await load();
        if (!controller.isClosed) controller.add(value);
      } while (again && !controller.isClosed);
    } catch (e, s) {
      if (!controller.isClosed) controller.addError(e, s);
    } finally {
      loading = false;
    }
  }

  controller = StreamController<T>(
    onListen: () {
      var ch = client.channel('$name-${_channelCounter++}');
      for (final s in sources) {
        ch = ch.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: s.table,
          filter: s.column == null
              ? null
              : PostgresChangeFilter(
                  type: PostgresChangeFilterType.eq,
                  column: s.column!,
                  value: s.value,
                ),
          callback: (_) => push(),
        );
      }
      channel = ch..subscribe();
      push();
    },
    onCancel: () async {
      final ch = channel;
      channel = null;
      if (ch != null) await client.removeChannel(ch);
    },
  );
  return controller.stream;
}
