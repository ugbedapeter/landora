import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:landora/core/services/image_validator.dart';

Uint8List bytes(List<int> head, [int size = 64]) =>
    Uint8List(size)..setRange(0, head.length, head);

final jpeg = bytes([0xFF, 0xD8, 0xFF, 0xE0]);
final png = bytes([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
final webp = bytes([
  0x52,
  0x49,
  0x46,
  0x46,
  0,
  0,
  0,
  0,
  0x57,
  0x45,
  0x42,
  0x50,
]);

void main() {
  test('detects JPEG, PNG and WebP by signature', () {
    expect(ImageValidator.sniff(jpeg), ImageFormat.jpeg);
    expect(ImageValidator.sniff(png), ImageFormat.png);
    expect(ImageValidator.sniff(webp), ImageFormat.webp);
    expect(
      ImageValidator.sniff(bytes([0x25, 0x50, 0x44, 0x46])),
      isNull,
      reason: 'PDF',
    );
    expect(ImageValidator.sniff(Uint8List(2)), isNull);
  });

  test('accepts the allowed formats', () {
    expect(ImageValidator.validate('a.jpg', jpeg), isNull);
    expect(ImageValidator.validate('a.JPEG', jpeg), isNull);
    expect(ImageValidator.validate('a.png', png), isNull);
    expect(ImageValidator.validate('a.webp', webp), isNull);
    expect(
      ImageValidator.validate('camera_photo', jpeg),
      isNull,
      reason: 'no extension: signature decides',
    );
  });

  test('refuses other types, renamed files, empty and oversized files', () {
    expect(ImageValidator.validate('a.heic', jpeg), isNotNull);
    expect(
      ImageValidator.validate('a.gif', bytes([0x47, 0x49, 0x46, 0x38])),
      isNotNull,
    );
    expect(
      ImageValidator.validate('script.jpg', bytes([0x3C, 0x73, 0x63])),
      isNotNull,
      reason: 'not really a JPEG',
    );
    expect(ImageValidator.validate('a.jpg', Uint8List(0)), isNotNull);
    expect(
      ImageValidator.validate(
        'a.jpg',
        bytes([0xFF, 0xD8, 0xFF], ImageValidator.maxBytes + 1),
      ),
      isNotNull,
    );
  });

  test('uploads use the detected format, not the file name', () {
    final format = ImageValidator.require('photo.jpg', png);
    expect(format.contentType, 'image/png');
    expect(format.extension, 'png');
    expect(
      () => ImageValidator.require('x.jpg', Uint8List(8)),
      throwsFormatException,
    );
  });
}
