import '../../../shared/enums/property_category.dart';
import '../../../shared/enums/transaction_type.dart';
import 'entities/listing_input.dart';

/// Steps of the add/edit listing workflow.
enum ListingStep {
  basics('Basic information', 'Title, description and category'),
  transaction('Transaction type', 'Sale, rent, short let or lease'),
  pricing('Pricing', 'Price, currency and negotiability'),
  location('Location', 'State, city, LGA and address'),
  specifications('Specifications', 'Rooms, parking and size'),
  amenities('Amenities', 'Features buyers and tenants look for'),
  images('Images', 'Upload, order and choose a cover'),
  preview('Preview', 'Review, save or submit');

  const ListingStep(this.title, this.subtitle);
  final String title;
  final String subtitle;
}

/// Listing form rules. Field validators take raw text (for form fields);
/// [stepErrors] and [submitErrors] check a whole [ListingInput].
///
/// The database re-checks required columns, so these rules are about a
/// good experience rather than the last line of defence.
abstract final class ListingValidator {
  static const minTitle = 10;
  static const maxTitle = 120;
  static const minDescription = 50;
  static const maxDescription = 5000;
  static const minImagesToSubmit = 3;
  static const maxImages = 20;
  static const maxPrice = 1e13;
  static const maxRooms = 100;
  static const maxArea = 10000000.0;

  /// Parses user-entered amounts like "₦1,500,000" or "1500000.50".
  static double? parseAmount(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(RegExp(r'[₦$,\s]'), '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static int? parseCount(String? raw) => int.tryParse(raw?.trim() ?? '');

  static String? title(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter a title for the listing';
    if (v.length < minTitle) return 'Use at least $minTitle characters';
    if (v.length > maxTitle) return 'Keep the title under $maxTitle characters';
    return null;
  }

  static String? description(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Describe the property';
    if (v.length < minDescription) {
      return 'Add a little more detail (at least $minDescription characters)';
    }
    if (v.length > maxDescription) {
      return 'Keep the description under $maxDescription characters';
    }
    return null;
  }

  static String? price(String? value) {
    if (value == null || value.trim().isEmpty) return 'Enter the price';
    final amount = parseAmount(value);
    if (amount == null) return 'Enter a valid amount, numbers only';
    if (amount <= 0) return 'Price must be greater than zero';
    if (amount >= maxPrice) return 'That amount is too large';
    return null;
  }

  static String? address(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Enter the street address or a landmark';
    if (v.length < 5) return 'Enter a fuller address';
    return null;
  }

  /// Validates a room/space count. Blank is allowed unless [required].
  static String? count(
    String? value, {
    required String label,
    bool required = false,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return required ? 'Enter the number of $label' : null;
    final n = int.tryParse(v);
    if (n == null || n < 0) return 'Enter a whole number';
    if (n > maxRooms) return 'That seems too high — check the number';
    return null;
  }

  /// Validates an area in m². Blank is allowed unless [required].
  static String? area(
    String? value, {
    required String label,
    bool required = false,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return required ? 'Enter the $label' : null;
    final n = parseAmount(v);
    if (n == null || n <= 0) return 'Enter a size greater than zero';
    if (n > maxArea) return 'That size is too large';
    return null;
  }

  /// Category and transaction combinations that don't make sense.
  static String? transactionFor(
    PropertyCategory? category,
    TransactionType? type,
  ) {
    if (type == null) return 'Choose how the property is offered';
    if (category == PropertyCategory.shortlet &&
        type != TransactionType.shortlet) {
      return 'Short-let properties must use the Short let transaction type';
    }
    if (type == TransactionType.shortlet &&
        category != null &&
        !const {
          PropertyCategory.house,
          PropertyCategory.apartment,
          PropertyCategory.shortlet,
          PropertyCategory.other,
        }.contains(category)) {
      return '${category.pluralLabel} can’t be listed as short lets';
    }
    return null;
  }

  /// Errors for one step, keyed by field name. Empty means the step is valid.
  static Map<String, String> stepErrors(ListingStep step, ListingInput input) {
    final errors = <String, String>{};
    void check(String field, String? error) {
      if (error != null) errors[field] = error;
    }

    final c = input.category;
    switch (step) {
      case ListingStep.basics:
        check('title', title(input.title));
        check('description', description(input.description));
        if (c == null) errors['category'] = 'Choose a property category';
      case ListingStep.transaction:
        check('transactionType', transactionFor(c, input.transactionType));
      case ListingStep.pricing:
        check('price', price(input.price?.toString()));
      case ListingStep.location:
        if (input.state == null) errors['state'] = 'Choose a state';
        if (input.city == null || input.city!.trim().isEmpty) {
          errors['city'] = 'Choose or enter a city or area';
        }
        if (input.lga == null) errors['lga'] = 'Choose a local government area';
        check('address', address(input.address));
      case ListingStep.specifications:
        if (c == null) break;
        if (c.hasBedrooms) {
          check(
            'bedrooms',
            count(
              input.bedrooms?.toString(),
              label: 'bedrooms',
              required: c.bedroomsRequired,
            ),
          );
        }
        if (c.hasBathrooms) {
          check(
            'bathrooms',
            count(
              input.bathrooms?.toString(),
              label: 'bathrooms',
              required: c.bedroomsRequired,
            ),
          );
        }
        if (c.hasToilets) {
          check('toilets', count(input.toilets?.toString(), label: 'toilets'));
        }
        if (c.hasParking) {
          check(
            'parkingSpaces',
            count(input.parkingSpaces?.toString(), label: 'parking spaces'),
          );
        }
        if (c.hasFloorArea) {
          check(
            'sizeSqm',
            area(input.sizeSqm?.toString(), label: 'property size'),
          );
        }
        if (c.hasLandSize) {
          check(
            'landSizeSqm',
            area(
              input.landSizeSqm?.toString(),
              label: 'land size',
              required: c.landSizeRequired,
            ),
          );
        }
      case ListingStep.amenities:
        break;
      case ListingStep.images:
        if (input.images.length > maxImages) {
          errors['images'] = 'You can upload up to $maxImages photos';
        }
      case ListingStep.preview:
        break;
    }
    return errors;
  }

  /// What must be fixed before a listing can be submitted for review.
  static List<String> submitErrors(ListingInput input) {
    final messages = <String>[
      for (final step in ListingStep.values) ...stepErrors(step, input).values,
    ];
    if (input.images.length < minImagesToSubmit) {
      messages.add(
        'Add at least $minImagesToSubmit photos (${input.images.length} added)',
      );
    }
    return messages;
  }

  /// The minimum needed to save a draft: a working title and a category.
  static List<String> draftErrors(ListingInput input) => [
    if (input.title.trim().length < 3)
      'Add a title (at least 3 characters) before saving',
    if (input.category == null) 'Choose a property category before saving',
    if (input.transactionType == null)
      'Choose a transaction type before saving',
  ];
}
