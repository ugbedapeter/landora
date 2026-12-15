import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/listings/data/repositories/demo_agent_listing_repository.dart';
import 'package:landora/features/listings/domain/entities/listing_input.dart';
import 'package:landora/features/properties/data/repositories/demo_property_repository.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/listing_status.dart';

import 'listing_rules_test.dart' show completeListing;

void main() {
  late DemoStore store;
  late DemoAgentListingRepository repo;
  const agent = DemoSeed.demoAgentId;

  setUp(() {
    store = DemoStore(latency: Duration.zero);
    repo = DemoAgentListingRepository(store);
  });

  test('lists only the agent’s own listings, in every status', () async {
    final mine = await repo.myListings(agent);
    expect(mine, isNotEmpty);
    expect(mine.every((p) => p.agentId == agent), isTrue);
    expect(
      mine.map((p) => p.status).toSet(),
      containsAll([ListingStatus.draft, ListingStatus.pendingReview]),
    );
  });

  test('agents cannot read or change another agent’s listing', () async {
    final other = store.properties.values.firstWhere((p) => p.agentId != agent);
    expect(
      () => repo.getListing(agent, other.id),
      throwsA(isA<NotFoundFailure>()),
    );
    expect(
      () => repo.changeStatus(agent, other.id, ListingStatus.archived),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('save draft, then submit for review — never published', () async {
    final draft = await repo.save(agent, completeListing());
    expect(draft.status, ListingStatus.draft);
    expect(draft.images, hasLength(3));
    expect(draft.images.first.isCover, isTrue);

    final submitted = await repo.save(
      agent,
      ListingInput.fromProperty(draft),
      submit: true,
    );
    expect(submitted.id, draft.id);
    expect(submitted.status, ListingStatus.pendingReview);

    // Pending listings stay out of the public marketplace.
    expect(
      () => DemoPropertyRepository(store).byId(draft.id),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('an agent cannot publish their own listing', () async {
    final pending = (await repo.myListings(agent))
        .firstWhere((p) => p.status == ListingStatus.pendingReview);
    expect(
      () => repo.changeStatus(agent, pending.id, ListingStatus.published),
      throwsA(isA<ValidationFailure>()),
    );
    expect(store.properties[pending.id]!.status, ListingStatus.pendingReview);
  });

  test('editing a published listing sends it back for review', () async {
    final published = await repo.save(agent, completeListing(), submit: true);
    // Simulate an admin approving it.
    store.properties[published.id] = store.properties[published.id]!.copyWith(
      status: ListingStatus.published,
    );

    final edited = await repo.save(
      agent,
      ListingInput.fromProperty(store.properties[published.id]!)
          .copyWith(price: 9000000),
    );
    expect(edited.status, ListingStatus.pendingReview);
  });

  test(
    'incomplete drafts cannot be submitted from the listings screen',
    () async {
      final draft = (await repo.myListings(agent))
          .firstWhere((p) => p.status == ListingStatus.draft);
      expect(
        () => repo.changeStatus(agent, draft.id, ListingStatus.pendingReview),
        throwsA(isA<ValidationFailure>()),
      );
    },
  );

  test('archive and restore as a draft', () async {
    final draft = (await repo.myListings(agent))
        .firstWhere((p) => p.status == ListingStatus.draft);
    final archived = await repo.changeStatus(
      agent,
      draft.id,
      ListingStatus.archived,
    );
    expect(archived.status, ListingStatus.archived);
    final restored = await repo.changeStatus(
      agent,
      draft.id,
      ListingStatus.draft,
    );
    expect(restored.status, ListingStatus.draft);
  });
}
