import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/listings/data/repositories/demo_agent_listing_repository.dart';
import 'package:landora/features/views/data/view_repositories.dart';
import 'package:landora/features/views/providers/view_providers.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/models/advertisement.dart';

void main() {
  late DemoStore store;
  String? user;

  ViewTracker tracker() => ViewTracker(
    DemoViewRepository(store),
    () => user,
    () => 'device-0123456789abcdef',
  );

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    user = null;
  });

  test('a listing counts each viewer once a day', () async {
    final p = store.properties.values.firstWhere(
      (p) => p.status == ListingStatus.published,
    );
    final before = store.views[p.id] ?? 0;

    tracker()
      ..listing(p)
      ..listing(p);
    // Another session on the same device the same day.
    tracker().listing(p);
    await settle();
    expect(store.views[p.id], before + 1);

    user = 'someone-else';
    tracker().listing(p);
    await settle();
    expect(store.views[p.id], before + 2);

    final mine = await DemoAgentListingRepository(store).myListings(p.agentId);
    expect(mine.firstWhere((l) => l.id == p.id).viewCount, before + 2);
  });

  test('the agent’s own visits and unpublished listings don’t count', () async {
    final p = store.properties.values.firstWhere(
      (p) => p.status == ListingStatus.published,
    );
    final before = store.views[p.id] ?? 0;
    user = p.agentId;
    tracker().listing(p);

    final draft = p.copyWith(id: 'draft-1', status: ListingStatus.draft);
    store.properties[draft.id] = draft;
    user = null;
    tracker().listing(draft);
    await settle();

    expect(store.views[p.id] ?? 0, before);
    expect(store.views[draft.id], isNull);
  });

  test('only live adverts count views', () async {
    final now = DateTime.now();
    final live = Advertisement(
      id: 'ad-live',
      title: 'Live',
      placement: AdPlacement.homeBanner,
      startsAt: now.subtract(const Duration(days: 1)),
      endsAt: now.add(const Duration(days: 1)),
      isActive: true,
    );
    final ended = Advertisement(
      id: 'ad-ended',
      title: 'Ended',
      placement: AdPlacement.homeBanner,
      startsAt: now.subtract(const Duration(days: 9)),
      endsAt: now.subtract(const Duration(days: 1)),
      isActive: true,
    );
    store.advertisements.addAll([live, ended]);

    tracker()
      ..ad(live)
      ..ad(ended);
    await settle();

    expect(store.views['ad-live'], 1);
    expect(store.views['ad-ended'], isNull);
  });
}
