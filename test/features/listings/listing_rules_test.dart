import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/errors/failure.dart';
import 'package:landora/features/listings/data/repositories/listing_save_rules.dart';
import 'package:landora/features/listings/domain/entities/listing_input.dart';
import 'package:landora/features/listings/domain/listing_status_policy.dart';
import 'package:landora/features/listings/domain/listing_validator.dart';
import 'package:landora/shared/enums/listing_status.dart';
import 'package:landora/shared/enums/property_category.dart';
import 'package:landora/shared/enums/transaction_type.dart';

ListingInput completeListing({int photos = 3}) => ListingInput(
  title: '3 Bedroom Apartment in Lekki Phase 1',
  description:
      'Bright, newly finished apartment with fitted kitchen, all rooms en suite, '
      'water treatment and dedicated parking.',
  category: PropertyCategory.apartment,
  transactionType: TransactionType.rent,
  price: 8500000,
  state: 'Lagos',
  city: 'Lekki Phase 1',
  lga: 'Eti-Osa',
  address: '12 Admiralty Way',
  bedrooms: 3,
  bathrooms: 3,
  images: [
    for (var i = 0; i < photos; i++)
      ListingImageDraft.picked(
        // A JPEG signature, so the photo passes content checks.
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, i]),
        'photo-$i.jpg',
      ),
  ],
);

void main() {
  group('ListingValidator fields', () {
    test('title length', () {
      expect(ListingValidator.title(''), isNotNull);
      expect(ListingValidator.title('Short'), isNotNull);
      expect(ListingValidator.title('A' * 121), isNotNull);
      expect(ListingValidator.title('Duplex in Ikoyi with pool'), isNull);
    });

    test('description length', () {
      expect(ListingValidator.description('Too short'), isNotNull);
      expect(ListingValidator.description('x' * 50), isNull);
      expect(ListingValidator.description('x' * 5001), isNotNull);
    });

    test('price accepts formatted naira and rejects zero or text', () {
      expect(ListingValidator.parseAmount('₦1,500,000'), 1500000);
      expect(ListingValidator.price('1,500,000'), isNull);
      expect(ListingValidator.price(''), isNotNull);
      expect(ListingValidator.price('0'), isNotNull);
      expect(ListingValidator.price('abc'), isNotNull);
      expect(ListingValidator.price('-200'), isNotNull);
    });

    test('room counts must be whole, non-negative and sensible', () {
      expect(
        ListingValidator.count('', label: 'bedrooms', required: true),
        isNotNull,
      );
      expect(ListingValidator.count('', label: 'toilets'), isNull);
      expect(ListingValidator.count('-1', label: 'toilets'), isNotNull);
      expect(ListingValidator.count('2.5', label: 'toilets'), isNotNull);
      expect(ListingValidator.count('101', label: 'toilets'), isNotNull);
      expect(
        ListingValidator.count('4', label: 'bedrooms', required: true),
        isNull,
      );
    });

    test('category and transaction combinations', () {
      expect(
        ListingValidator.transactionFor(PropertyCategory.apartment, null),
        isNotNull,
      );
      expect(
        ListingValidator.transactionFor(
          PropertyCategory.shortlet,
          TransactionType.rent,
        ),
        isNotNull,
      );
      expect(
        ListingValidator.transactionFor(
          PropertyCategory.land,
          TransactionType.shortlet,
        ),
        isNotNull,
      );
      expect(
        ListingValidator.transactionFor(
          PropertyCategory.apartment,
          TransactionType.shortlet,
        ),
        isNull,
      );
      expect(
        ListingValidator.transactionFor(
          PropertyCategory.land,
          TransactionType.lease,
        ),
        isNull,
      );
    });
  });

  group('ListingValidator steps', () {
    test('a complete listing passes every step', () {
      final input = completeListing();
      for (final step in ListingStep.values) {
        expect(
          ListingValidator.stepErrors(step, input),
          isEmpty,
          reason: step.name,
        );
      }
      expect(ListingValidator.submitErrors(input), isEmpty);
    });

    test('location step requires state, city, LGA and address', () {
      final errors = ListingValidator.stepErrors(
        ListingStep.location,
        const ListingInput(),
      );
      expect(errors.keys, containsAll(['state', 'city', 'lga', 'address']));
    });

    test('specifications follow the category', () {
      // Apartments need bedrooms; land needs a land size but no bedrooms.
      final apartment = completeListing().copyWith(bedrooms: null);
      expect(
        ListingValidator.stepErrors(ListingStep.specifications, apartment),
        contains('bedrooms'),
      );

      final land = completeListing().copyWith(
        category: PropertyCategory.land,
        bedrooms: null,
        bathrooms: null,
      );
      final landErrors = ListingValidator.stepErrors(
        ListingStep.specifications,
        land,
      );
      expect(landErrors, isNot(contains('bedrooms')));
      expect(landErrors, contains('landSizeSqm'));
      expect(
        ListingValidator.stepErrors(
          ListingStep.specifications,
          land.copyWith(landSizeSqm: 600),
        ),
        isEmpty,
      );
    });

    test('submission needs at least three photos', () {
      final errors = ListingValidator.submitErrors(completeListing(photos: 2));
      expect(
        errors.single,
        contains('at least ${ListingValidator.minImagesToSubmit} photos'),
      );
    });

    test('a draft only needs a working title, category and transaction', () {
      expect(ListingValidator.draftErrors(const ListingInput()), hasLength(3));
      expect(
        ListingValidator.draftErrors(
          const ListingInput(
            title: 'Yaba flat',
            category: PropertyCategory.apartment,
            transactionType: TransactionType.rent,
          ),
        ),
        isEmpty,
      );
    });
  });

  group('ListingStatusPolicy', () {
    test('agents can never publish or reject a listing', () {
      for (final from in ListingStatus.values) {
        expect(
          ListingStatusPolicy.canTransition(
            from,
            ListingStatus.published,
            ListingActor.agent,
          ),
          isFalse,
          reason: from.name,
        );
        expect(
          ListingStatusPolicy.canTransition(
            from,
            ListingStatus.rejected,
            ListingActor.agent,
          ),
          isFalse,
          reason: from.name,
        );
        expect(
          ListingStatusPolicy.agentActions(from),
          isNot(contains(ListingStatus.published)),
        );
      }
      expect(
        () => ListingStatusPolicy.ensure(
          ListingStatus.pendingReview,
          ListingStatus.published,
          ListingActor.agent,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('admins publish or reject pending listings', () {
      expect(
        ListingStatusPolicy.canTransition(
          ListingStatus.pendingReview,
          ListingStatus.published,
          ListingActor.admin,
        ),
        isTrue,
      );
      expect(
        ListingStatusPolicy.canTransition(
          ListingStatus.pendingReview,
          ListingStatus.rejected,
          ListingActor.admin,
        ),
        isTrue,
      );
      expect(
        ListingStatusPolicy.canTransition(
          ListingStatus.draft,
          ListingStatus.published,
          ListingActor.admin,
        ),
        isFalse,
      );
    });

    test('agents can submit, withdraw, mark sold or rented, and archive', () {
      bool agent(ListingStatus a, ListingStatus b) =>
          ListingStatusPolicy.canTransition(a, b, ListingActor.agent);
      expect(agent(ListingStatus.draft, ListingStatus.pendingReview), isTrue);
      expect(agent(ListingStatus.pendingReview, ListingStatus.draft), isTrue);
      expect(agent(ListingStatus.published, ListingStatus.sold), isTrue);
      expect(agent(ListingStatus.published, ListingStatus.rented), isTrue);
      expect(agent(ListingStatus.published, ListingStatus.archived), isTrue);
      expect(agent(ListingStatus.archived, ListingStatus.draft), isTrue);
      expect(agent(ListingStatus.sold, ListingStatus.published), isFalse);
    });

    test('editing a live listing sends it back for review', () {
      expect(
        ListingStatusPolicy.statusAfterAgentEdit(ListingStatus.published),
        ListingStatus.pendingReview,
      );
      expect(
        ListingStatusPolicy.statusAfterAgentEdit(ListingStatus.rejected),
        ListingStatus.draft,
      );
      expect(
        ListingStatusPolicy.statusAfterAgentEdit(ListingStatus.draft),
        ListingStatus.draft,
      );
    });
  });

  group('statusAfterSave', () {
    test('new listings start as drafts and submit to pending review', () {
      expect(
        statusAfterSave(completeListing(), current: null, submit: false),
        ListingStatus.draft,
      );
      expect(
        statusAfterSave(completeListing(), current: null, submit: true),
        ListingStatus.pendingReview,
      );
    });

    test('never produces published, whatever the current status', () {
      for (final current in ListingStatus.values.where(
        (s) => s.isEditableByAgent,
      )) {
        for (final submit in [false, true]) {
          final status = statusAfterSave(
            completeListing(),
            current: current,
            submit: submit,
          );
          expect(
            status,
            isNot(ListingStatus.published),
            reason: '$current submit=$submit',
          );
        }
      }
    });

    test('incomplete listings can be saved as drafts but not submitted', () {
      final partial = completeListing().copyWith(price: null, images: const []);
      expect(
        statusAfterSave(partial, current: null, submit: false),
        ListingStatus.draft,
      );
      expect(
        () => statusAfterSave(partial, current: null, submit: true),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('sold listings are locked', () {
      expect(
        () => statusAfterSave(
          completeListing(),
          current: ListingStatus.sold,
          submit: false,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('ListingInput', () {
    test('the cover photo comes first when saved', () {
      final input = completeListing();
      final last = input.images.last;
      final ordered = input.copyWith(coverKey: last.key).orderedImages;
      expect(ordered.first, last);
      expect(ordered, hasLength(3));
    });

    test('normalised drops fields the category does not use', () {
      final land = completeListing().copyWith(
        category: PropertyCategory.land,
        landSizeSqm: 500,
      );
      final n = land.normalised();
      expect(n.bedrooms, isNull);
      expect(n.bathrooms, isNull);
      expect(n.landSizeSqm, 500);
    });
  });
}
