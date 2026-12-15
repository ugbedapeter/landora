import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/services/file_picker_service.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

/// A real 1×1 PNG, so content checks pass.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakePicker extends FilePickerService {
  _FakePicker(this.file);
  final PickedFile? file;

  @override
  Future<PickedFile?> pickImage({
    bool camera = false,
    bool frontCamera = false,
    double maxWidth = 2000,
  }) async => file;
}

void main() {
  testWidgets('a participant sends a photo with a caption', (tester) async {
    final store = DemoStore(latency: Duration.zero);
    await openAt(
      tester,
      '/chat/conv-1',
      size: desktop,
      signedInAs: customerEmail,
      store: store,
      extra: [
        filePickerServiceProvider.overrideWithValue(
          _FakePicker(PickedFile(name: 'living-room.png', bytes: _png)),
        ),
      ],
    );

    await tester.tap(find.byKey(const Key('chat-attach')));
    await settle(tester);
    expect(find.byKey(const Key('chat-pending-photo')), findsOneWidget);
    expect(find.text('Add a caption…'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('chat-input')), 'The view');
    await tester.tap(find.byKey(const Key('chat-send')));
    await settle(tester);

    final sent = store.messages.last;
    expect(sent.hasImage, isTrue);
    expect(sent.body, 'The view');
    expect(find.byKey(const Key('chat-pending-photo')), findsNothing);
    expect(find.bySemanticsLabel('Photo'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo alone can be sent and previews as a photo', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    await openAt(
      tester,
      '/chat/conv-1',
      size: desktop,
      signedInAs: customerEmail,
      store: store,
      extra: [
        filePickerServiceProvider.overrideWithValue(
          _FakePicker(PickedFile(name: 'kitchen.png', bytes: _png)),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('chat-attach')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('chat-send')));
    await settle(tester);

    expect(store.messages.last.body, isEmpty);
    expect(
      store.conversations.firstWhere((c) => c.id == 'conv-1').lastMessage,
      '📷 Photo',
    );
  });

  testWidgets('a photo opens full screen over the agent workspace', (
    tester,
  ) async {
    final store = DemoStore(latency: Duration.zero);
    await openAt(
      tester,
      '/agent/messages',
      size: desktop,
      signedInAs: agentEmail,
      store: store,
      extra: [
        filePickerServiceProvider.overrideWithValue(
          _FakePicker(PickedFile(name: 'site.png', bytes: _png)),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('chat-attach')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('chat-send')));
    await settle(tester);

    expect(store.messages.last.hasImage, isTrue);
    final photo = find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == 'Photo',
    );
    expect(photo, findsWidgets);
    await tester.tap(photo.last);
    await settle(tester);
    final viewer = find.byKey(const Key('chat-photo-viewer'));
    expect(viewer, findsOneWidget);
    // It covers the whole window, sidebar included, not just the chat pane.
    expect(tester.getRect(viewer), Offset.zero & desktop);

    await tester.tap(find.byKey(const Key('close-chat-photo')));
    await settle(tester);
    expect(viewer, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('files that are not images are refused', (tester) async {
    await openAt(
      tester,
      '/chat/conv-1',
      size: desktop,
      signedInAs: customerEmail,
      extra: [
        filePickerServiceProvider.overrideWithValue(
          _FakePicker(
            PickedFile(name: 'notes.png', bytes: utf8.encode('not a photo')),
          ),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('chat-attach')));
    await settle(tester);
    expect(find.byKey(const Key('chat-pending-photo')), findsNothing);
    expect(find.textContaining('isn’t a valid'), findsOneWidget);
  });
}
