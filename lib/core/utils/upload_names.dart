import 'dart:math';

final _random = Random.secure();

/// A unique, unguessable storage file name (without extension).
///
/// Avoids `1 << 32`: on the web that constant is 0, and
/// `Random.nextInt(0)` throws, which broke every web upload.
String uniqueUploadName() {
  final a = _random.nextInt(0x40000000).toRadixString(36);
  final b = _random.nextInt(0x40000000).toRadixString(36);
  return '${DateTime.now().millisecondsSinceEpoch}-$a$b';
}
