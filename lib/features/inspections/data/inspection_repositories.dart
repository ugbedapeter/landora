import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/supabase_errors.dart';
import '../../../shared/data/demo/demo_store.dart';
import '../../../shared/enums/inspection_status.dart';
import '../../../shared/enums/listing_status.dart';
import '../../../shared/enums/notification_type.dart';
import '../../../shared/models/app_user.dart';
import '../../../shared/models/inspection.dart';
import '../../../shared/models/property.dart';
import '../domain/inspection_repository.dart';
import '../domain/inspection_rules.dart';

String? _clean(String? s) => (s?.trim().isEmpty ?? true) ? null : s!.trim();

/// What the other party is told about a status change.
String inspectionUpdateTitle(InspectionStatus to, {required bool byAgent}) =>
    switch (to) {
      InspectionStatus.accepted =>
        byAgent ? 'Inspection accepted' : 'New inspection time accepted',
      InspectionStatus.declined => 'Inspection declined',
      InspectionStatus.rescheduled => 'New inspection time proposed',
      InspectionStatus.completed => 'Inspection marked completed',
      InspectionStatus.cancelled => 'Inspection cancelled',
      InspectionStatus.pending => 'Inspection requested',
    };

class DemoInspectionRepository implements InspectionRepository {
  DemoInspectionRepository(this._store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DemoStore _store;
  final DateTime Function() _clock;

  @override
  Future<InspectionRequest> request({
    required Property property,
    required AppUser customer,
    required DateTime scheduledFor,
    required String phone,
    String? note,
  }) async {
    await _store.delay();
    final now = _clock();
    if (!_store.settings.inspectionsEnabled) {
      throw const ValidationFailure(
        'Inspection booking is paused at the moment. Message the agent instead.',
      );
    }
    if (_store.isSuspended(customer.id)) {
      throw const AuthFailure('Your account is suspended.');
    }
    final listing = _store.properties[property.id];
    if (listing == null || listing.status != ListingStatus.published) {
      throw const NotFoundFailure('This listing is no longer available.');
    }
    if (listing.agentId == customer.id) {
      throw const ValidationFailure(
        'You can’t book an inspection of your own listing.',
      );
    }
    if (phone.trim().length < 7) {
      throw const ValidationFailure(
        'Add a phone number so the agent can reach you.',
      );
    }
    final slotError = InspectionRules.validateSlot(scheduledFor, now: now);
    if (slotError != null) throw ValidationFailure(slotError);
    if (_store.inspections.any(
      (i) =>
          i.propertyId == property.id &&
          i.customerId == customer.id &&
          i.status.isActive,
    )) {
      throw const ValidationFailure(
        'You already have an open inspection request for this property.',
      );
    }
    if (InspectionRules.bookedSlots(
      _store.inspections,
      property.id,
    ).contains(scheduledFor)) {
      throw const ValidationFailure(
        'That time is already taken. Choose another slot.',
      );
    }
    final request = InspectionRequest(
      id: _store.newId('ins'),
      propertyId: property.id,
      agentId: property.agentId,
      customerId: customer.id,
      customerName: customer.fullName,
      customerPhone: phone.trim(),
      scheduledFor: scheduledFor,
      createdAt: now,
      updatedAt: now,
      note: _clean(note),
      propertyTitle: property.title,
    );
    _store.inspections.insert(0, request);
    _store.emit(DemoTable.inspections);
    _store.notify(
      property.agentId,
      NotificationType.inspection,
      'New inspection request',
      body: '${customer.fullName} · ${property.title}',
      route: '/agent/inspections',
    );
    return request;
  }

  List<InspectionRequest> _sorted(Iterable<InspectionRequest> items) =>
      items.toList()..sort((a, b) => a.displayTime.compareTo(b.displayTime));

  @override
  Future<List<InspectionRequest>> agentInspections(String agentId) async {
    await _store.delay();
    return _sorted(_store.inspections.where((i) => i.agentId == agentId));
  }

  @override
  Future<List<InspectionRequest>> customerInspections(String customerId) async {
    await _store.delay();
    return _sorted(_store.inspections.where((i) => i.customerId == customerId));
  }

  @override
  Future<Set<DateTime>> bookedSlots(String propertyId) async {
    await _store.delay();
    return InspectionRules.bookedSlots(_store.inspections, propertyId);
  }

  @override
  Future<InspectionRequest> update(
    String userId,
    String id,
    InspectionStatus to, {
    DateTime? proposedFor,
    String? note,
  }) async {
    await _store.delay();
    final now = _clock();
    final index = _store.inspections.indexWhere((i) => i.id == id);
    if (index < 0) throw const NotFoundFailure();
    final current = _store.inspections[index];
    final InspectionActor actor;
    if (current.agentId == userId) {
      actor = InspectionActor.agent;
    } else if (current.customerId == userId) {
      actor = InspectionActor.customer;
    } else {
      throw const NotFoundFailure();
    }
    InspectionRules.ensure(current, to, actor, now: now);
    final noteError = InspectionRules.validateNote(note);
    if (noteError != null) throw ValidationFailure(noteError);

    var next = current.copyWith(status: to, updatedAt: now);
    if (actor == InspectionActor.agent && to == InspectionStatus.rescheduled) {
      if (proposedFor == null) {
        throw const ValidationFailure('Choose the new time to propose.');
      }
      final slotError = InspectionRules.validateSlot(proposedFor, now: now);
      if (slotError != null) throw ValidationFailure(slotError);
      if (InspectionRules.bookedSlots(
        _store.inspections,
        current.propertyId,
        excludeId: id,
      ).contains(proposedFor)) {
        throw const ValidationFailure(
          'That time is already taken at this property.',
        );
      }
      next = next.copyWith(
        proposedFor: proposedFor,
        responseNote: _clean(note),
      );
    } else if (actor == InspectionActor.customer &&
        to == InspectionStatus.accepted) {
      next = next.copyWith(
        scheduledFor: current.proposedFor!,
        proposedFor: null,
      );
    } else if (actor == InspectionActor.agent) {
      next = next.copyWith(responseNote: _clean(note) ?? current.responseNote);
    }
    _store.inspections[index] = next;
    _store.emit(DemoTable.inspections);

    final byAgent = actor == InspectionActor.agent;
    _store.notify(
      byAgent ? current.customerId : current.agentId,
      NotificationType.inspection,
      inspectionUpdateTitle(to, byAgent: byAgent),
      body: current.propertyTitle ?? '',
      route: byAgent ? '/account/inspections' : '/agent/inspections',
    );
    return next;
  }
}

/// Supabase implementation. The `enforce_inspection_rules` trigger
/// re-validates every insert and status change, sets the agent and title
/// from the listing, and moves an accepted proposal into `scheduled_for`.
class SupabaseInspectionRepository implements InspectionRepository {
  SupabaseInspectionRepository(this._client);

  final SupabaseClient _client;

  SupabaseQueryBuilder get _table => _client.from('inspections');

  @override
  Future<InspectionRequest> request({
    required Property property,
    required AppUser customer,
    required DateTime scheduledFor,
    required String phone,
    String? note,
  }) => guardSupabase(() async {
    final slotError = InspectionRules.validateSlot(
      scheduledFor,
      now: DateTime.now(),
    );
    if (slotError != null) throw ValidationFailure(slotError);
    final row = await _table
        .insert({
          'property_id': property.id,
          'customer_id': customer.id,
          'customer_name': customer.fullName,
          'customer_phone': phone.trim(),
          'scheduled_for': scheduledFor.toUtc().toIso8601String(),
          'note': _clean(note),
        })
        .select()
        .single();
    return InspectionRequest.fromJson(row);
  });

  @override
  Future<List<InspectionRequest>> agentInspections(String agentId) =>
      guardSupabase(() async {
        final rows = await _table
            .select()
            .eq('agent_id', agentId)
            .order('scheduled_for');
        return rows.map(InspectionRequest.fromJson).toList();
      });

  @override
  Future<List<InspectionRequest>> customerInspections(String customerId) =>
      guardSupabase(() async {
        final rows = await _table
            .select()
            .eq('customer_id', customerId)
            .order('scheduled_for');
        return rows.map(InspectionRequest.fromJson).toList();
      });

  @override
  Future<Set<DateTime>> bookedSlots(String propertyId) =>
      guardSupabase(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'inspection_booked_slots',
          params: {'p_property_id': propertyId},
        );
        return {
          for (final r in rows)
            DateTime.parse(r is Map ? r['slot'] as String : r as String)
                .toLocal(),
        };
      });

  @override
  Future<InspectionRequest> update(
    String userId,
    String id,
    InspectionStatus to, {
    DateTime? proposedFor,
    String? note,
  }) => guardSupabase(() async {
    final current = InspectionRequest.fromJson(
      await _table.select().eq('id', id).single(),
    );
    final actor = current.agentId == userId
        ? InspectionActor.agent
        : InspectionActor.customer;
    InspectionRules.ensure(current, to, actor, now: DateTime.now());
    final values = <String, Object?>{'status': to.dbValue};
    if (actor == InspectionActor.agent) {
      if (to == InspectionStatus.rescheduled) {
        if (proposedFor == null) {
          throw const ValidationFailure('Choose the new time to propose.');
        }
        values['proposed_for'] = proposedFor.toUtc().toIso8601String();
      }
      if (_clean(note) != null) values['response_note'] = _clean(note);
    }
    final row = await _table.update(values).eq('id', id).select().single();
    return InspectionRequest.fromJson(row);
  });
}
