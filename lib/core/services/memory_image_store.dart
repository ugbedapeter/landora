import 'dart:typed_data';

/// Holds image bytes uploaded while running against the in-memory demo
/// backend, addressed by `memory://` URLs. [AppNetworkImage] resolves these
/// so demo uploads display exactly like hosted images.
abstract final class MemoryImageStore {
  static const scheme = 'memory://';
  static final Map<String, Uint8List> _images = {};
  static int _counter = 0;

  static String put(Uint8List bytes) {
    final url = '$scheme${++_counter}-${DateTime.now().microsecondsSinceEpoch}';
    _images[url] = bytes;
    return url;
  }

  static Uint8List? get(String url) => _images[url];

  static void remove(String url) => _images.remove(url);

  static bool isMemoryUrl(String url) => url.startsWith(scheme);
}
