import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/inspections/data/inspection_repositories.dart';
import 'package:landora/features/inspections/domain/inspection_rules.dart';
import 'package:landora/shared/data/demo/demo_seed.dart';
import 'package:landora/shared/data/demo/demo_store.dart';
import 'package:landora/shared/enums/inspection_status.dart';
import 'package:landora/shared/enums/notification_type.dart';
import 'package:landora/shared/models/app_user.dart';
import 'package:landora/shared/models/inspection.dart';
import 'package:landora/shared/models/property.dart';

void main() {
  // A fixed Monday morning keeps slot maths deterministic.
  final now = DateTime(2026, 12, 7, 8);
  DateTime slot(int days, int hour) =>
      DateTime(now.year, now.month, now.day + days, hour);

  group('InspectionRules.validateSlot', () {
    test('accepts on-the-hour slots 9 AM–5 PM within 60 days', () {
      expect(InspectionRules.validateSlot(slot(1, 9), now: now), isNull);
      expect(InspectionRules.validateSlot(slot(1, 17), now: now), isNull);
      expect(InspectionRules.validateSlot(slot(60, 12), now: now), isNull);
    });

    test('refuses invalid times', () {
      expect(
        InspectionRules.validateSlot(slot(1, 8), now: now),
        isNotNull,
        reason: 'too early',
      );
      expect(
        InspectionRules.validateSlot(slot(1, 18), now: now),
        isNotNull,
        reason: 'too late',
      );
      expect(
        InspectionRules.validateSlot(
          slot(1, 9).add(const Duration(minutes: 30)),
          now: now,
        ),
        isNotNull,
      );
      expect(
        InspectionRules.validateSlot(slot(-1, 10), now: now),
        isNotNull,
        reason: 'past',
      );
      expect(
        InspectionRules.validateSlot(slot(0, 9), now: now),
        isNotNull,
        reason: 'under 2 hours notice',
      );
      expect(
        InspectionRules.validateSlot(slot(0, 10), now: now),
        isNull,
        reason: 'exactly 2 hours',
      );
      expect(
        InspectionRules.validateSlot(slot(61, 10), now: now),
        isNotNull,
        reason: 'beyond 60 days',
      );
    });

    test('notes are limited', () {
      expect(InspectionRules.validateNote('a' * 500), isNull);
      expect(InspectionRules.validateNote('a' * 501), isNotNull);
    });
  });

  group('InspectionRules transitions', () {
    InspectionRequest req(
      InspectionStatus s, {
      DateTime? at,
      DateTime? proposed,
    }) => InspectionRequest(
      id: 'i',
      propertyId: 'p',
      agentId: 'a',
      customerId: 'c',
      customerName: 'C',
      scheduledFor: at ?? slot(2, 10),
      createdAt: now,
      status: s,
      proposedFor: proposed,
    );

    test('agents accept, decline or reschedule pending requests', () {
      final r = req(InspectionStatus.pending);
      for (final to in [
        InspectionStatus.accepted,
        InspectionStatus.declined,
        InspectionStatus.rescheduled,
      ]) {
        expect(
          InspectionRules.canMove(r, to, InspectionActor.agent, now: now),
          isTrue,
          reason: '$to',
        );
      }
      expect(
        InspectionRules.canMove(
          r,
          InspectionStatus.completed,
          InspectionActor.agent,
          now: now,
        ),
        isFalse,
      );
    });

    test('customers can only cancel, or accept a proposed time', () {
      final pending = req(InspectionStatus.pending);
      expect(
        InspectionRules.canMove(
          pending,
          InspectionStatus.accepted,
          InspectionActor.customer,
          now: now,
        ),
        isFalse,
      );
      expect(
        InspectionRules.canMove(
          pending,
          InspectionStatus.cancelled,
          InspectionActor.customer,
          now: now,
        ),
        isTrue,
      );
      final proposed = req(InspectionStatus.rescheduled, proposed: slot(3, 11));
      expect(
        InspectionRules.canMove(
          proposed,
          InspectionStatus.accepted,
          InspectionActor.customer,
          now: now,
        ),
        isTrue,
      );
    });

    test('time-based rules', () {
      final future = req(InspectionStatus.accepted);
      expect(
        InspectionRules.canMove(
          future,
          InspectionStatus.completed,
          InspectionActor.agent,
          now: now,
        ),
        isFalse,
        reason: 'cannot complete before it happens',
      );
      final past = req(InspectionStatus.accepted, at: slot(-1, 10));
      expect(
        InspectionRules.canMove(
          past,
          InspectionStatus.completed,
          InspectionActor.agent,
          now: now,
        ),
        isTrue,
      );
      expect(
        InspectionRules.canMove(
          past,
          InspectionStatus.cancelled,
          InspectionActor.customer,
          now: now,
        ),
        isFalse,
        reason: 'past inspections cannot be cancelled',
      );
      final stale = req(InspectionStatus.rescheduled, proposed: slot(-1, 10));
      expect(
        InspectionRules.canMove(
          stale,
          InspectionStatus.accepted,
          InspectionActor.customer,
          now: now,
        ),
        isFalse,
      );
    });

    test('closed requests cannot change', () {
      for (final s in [
        InspectionStatus.declined,
        InspectionStatus.completed,
        InspectionStatus.cancelled,
      ]) {
        expect(
          InspectionRules.actionsFor(req(s), InspectionActor.agent, now: now),
          isEmpty,
          reason: '$s',
        );
        expect(
          InspectionRules.actionsFor(
            req(s),
            InspectionActor.customer,
            now: now,
          ),
          isEmpty,
          reason: '$s',
        );
      }
    });
  });

  group('DemoInspectionRepository', () {
    late DemoStore store;
    late DemoInspectionRepository repo;
    late Property property;
    const customer = AppUser(
      id: 'cust-9',
      email: 'n@x.ng',
      fullName: 'Ngozi Eze',
    );
    const agent = DemoSeed.demoAgentId;

    setUp(() {
      store = DemoStore(latency: Duration.zero, now: now);
      repo = DemoInspectionRepository(store, clock: () => now);
      property = store.publishedProperties.firstWhere(
        (p) => p.agentId == agent,
      );
    });

    Future<InspectionRequest> book([DateTime? at]) => repo.request(
      property: property,
      customer: customer,
      scheduledFor: at ?? slot(2, 10),
      phone: '08031234567',
    );

    test(
      'a request is pending, for the listing’s agent, who is notified',
      () async {
        final r = await book();
        expect(r.status, InspectionStatus.pending);
        expect(r.agentId, agent);
        expect(store.notifications.first.userId, agent);
        expect(store.notifications.first.type, NotificationType.inspection);
      },
    );

    test('invalid, duplicate and double-booked requests are refused', () async {
      await expectLater(book(slot(2, 20)), throwsA(isA<ValidationFailure>()));
      await book();
      await expectLater(
        book(slot(3, 10)),
        throwsA(isA<ValidationFailure>()),
        reason: 'one open request',
      );
      const second = AppUser(id: 'cust-8', email: 's@x.ng', fullName: 'Second');
      await expectLater(
        repo.request(
          property: property,
          customer: second,
          scheduledFor: slot(2, 10),
          phone: '08030000000',
        ),
        throwsA(isA<ValidationFailure>()),
        reason: 'slot taken',
      );
    });

    test('a phone number is required', () async {
      await expectLater(
        repo.request(
          property: property,
          customer: customer,
          scheduledFor: slot(2, 10),
          phone: ' ',
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('bookings can be paused by the platform', () async {
      store.settings = store.settings.copyWith(inspectionsEnabled: false);
      await expectLater(book(), throwsA(isA<ValidationFailure>()));
    });

    test(
      'reschedule then accept moves the inspection to the proposed time',
      () async {
        final r = await book();
        final proposed = await repo.update(
          agent,
          r.id,
          InspectionStatus.rescheduled,
          proposedFor: slot(4, 15),
          note: 'Tuesday is full',
        );
        expect(proposed.status, InspectionStatus.rescheduled);
        expect(proposed.displayTime, slot(4, 15));
        expect(store.notifications.first.userId, customer.id);

        final accepted = await repo.update(
          customer.id,
          r.id,
          InspectionStatus.accepted,
        );
        expect(accepted.status, InspectionStatus.accepted);
        expect(accepted.scheduledFor, slot(4, 15));
        expect(accepted.proposedFor, isNull);
      },
    );

    test('customers cannot accept their own request and strangers cannot change it', () async {
      final r = await book();
      await expectLater(
        repo.update(customer.id, r.id, InspectionStatus.accepted),
        throwsA(isA<ValidationFailure>()),
      );
      await expectLater(
        repo.update('cust-2', r.id, InspectionStatus.cancelled),
        throwsA(isA<Failure>()),
      );
      expect(
        store.inspections.firstWhere((i) => i.id == r.id).status,
        InspectionStatus.pending,
      );
    });

    test('each side lists only their own inspections', () async {
      await book();
      final mine = await repo.customerInspections(customer.id);
      expect(mine.every((i) => i.customerId == customer.id), isTrue);
      final agents = await repo.agentInspections(agent);
      expect(agents.every((i) => i.agentId == agent), isTrue);
    });
  });
}
