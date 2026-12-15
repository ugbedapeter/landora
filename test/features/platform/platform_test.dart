import 'package:flutter_test/flutter_test.dart';
import 'package:landora/features/platform/data/platform_repositories.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/ad_placement.dart';
import 'package:landora/shared/models/advertisement.dart';

void main() {
  final now = DateTime.now();

  Advertisement ad(
    String id, {
    bool active = true,
    int startDays = -1,
    int endDays = 1,
    AdPlacement p = AdPlacement.homeBanner,
  }) => Advertisement(
    id: id,
    title: 'Ad $id',
    placement: p,
    startsAt: now.add(Duration(days: startDays)),
    endsAt: now.add(Duration(days: endDays)),
    isActive: active,
  );

  test('only active ads within their dates are shown, per placement', () async {
    final store = DemoStore(latency: Duration.zero)
      ..advertisements.addAll([
        ad('live'),
        ad('paused', active: false),
        ad('future', startDays: 2, endDays: 5),
        ad('ended', startDays: -5, endDays: -1),
        ad('explore', p: AdPlacement.exploreTop),
      ]);
    final repo = DemoPlatformRepository(store);
    expect((await repo.liveAds(AdPlacement.homeBanner)).map((a) => a.id), [
      'live',
    ]);
    expect((await repo.liveAds(AdPlacement.exploreTop)).map((a) => a.id), [
      'explore',
    ]);
  });

  test('ad status labels', () {
    expect(ad('a').statusLabel(now), 'Live');
    expect(ad('b', active: false).statusLabel(now), 'Inactive');
    expect(ad('c', startDays: 1, endDays: 2).statusLabel(now), 'Scheduled');
    expect(ad('d', startDays: -3, endDays: -1).statusLabel(now), 'Ended');
  });

  test('demo mode has no ads unless an admin creates one', () async {
    final repo = DemoPlatformRepository(DemoStore(latency: Duration.zero));
    expect(await repo.liveAds(AdPlacement.homeBanner), isEmpty);
    expect((await repo.settings()).inspectionsEnabled, isTrue);
  });
}
