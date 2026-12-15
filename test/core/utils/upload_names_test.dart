import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/utils/upload_names.dart';

void main() {
  test('upload names are unique and storage-safe', () {
    final names = {for (var i = 0; i < 200; i++) uniqueUploadName()};
    expect(names, hasLength(200));
    for (final n in names) {
      expect(n, matches(RegExp(r'^\d+-[0-9a-z]+$')));
    }
  });
}
