import 'dart:typed_data';

/// Image formats accepted for listing photos and avatars. The storage
/// buckets allow exactly these MIME types.
enum ImageFormat {
  jpeg('image/jpeg', 'jpg'),
  png('image/png', 'png'),
  webp('image/webp', 'webp');

  const ImageFormat(this.contentType, this.extension);
  final String contentType;
  final String extension;
}

/// Checks a picked image before upload: allowed extension, size, and that
/// the bytes really are a JPEG, PNG or WebP (by file signature), so a
/// renamed file can't slip through. The bucket's MIME allow-list and size
/// limit enforce the same rules server-side.
abstract final class ImageValidator {
  static const maxBytes = 10 * 1024 * 1024;
  static const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  /// The format from the file's leading bytes, or null if unrecognised.
  static ImageFormat? sniff(Uint8List bytes) {
    bool at(int offset, List<int> sig) {
      if (bytes.length < offset + sig.length) return false;
      for (var i = 0; i < sig.length; i++) {
        if (bytes[offset + i] != sig[i]) return false;
      }
      return true;
    }

    if (at(0, const [0xFF, 0xD8, 0xFF])) return ImageFormat.jpeg;
    if (at(0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return ImageFormat.png;
    }
    // "RIFF" .... "WEBP"
    if (at(0, const [0x52, 0x49, 0x46, 0x46]) &&
        at(8, const [0x57, 0x45, 0x42, 0x50])) {
      return ImageFormat.webp;
    }
    return null;
  }

  static String _extension(String name) {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// Null when the image can be uploaded, otherwise a short reason.
  static String? validate(String fileName, Uint8List bytes) {
    final ext = _extension(fileName);
    // Some pickers return names without an extension; the signature decides.
    if (ext.isNotEmpty && !allowedExtensions.contains(ext)) {
      return '“$fileName” isn’t a JPG, PNG or WebP image.';
    }
    if (bytes.isEmpty) return '“$fileName” is empty.';
    if (bytes.lengthInBytes > maxBytes) return '“$fileName” is over 10 MB.';
    if (sniff(bytes) == null) {
      return '“$fileName” isn’t a valid JPG, PNG or WebP image.';
    }
    return null;
  }

  /// The format to upload as. Throws [FormatException] for invalid files.
  static ImageFormat require(String fileName, Uint8List bytes) {
    final error = validate(fileName, bytes);
    if (error != null) throw FormatException(error);
    return sniff(bytes)!;
  }
}
