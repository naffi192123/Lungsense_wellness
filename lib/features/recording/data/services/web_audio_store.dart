import 'dart:typed_data';

/// In-memory byte store used on Web where dart:io File paths are unavailable.
class WebAudioStore {
  static final Map<String, Uint8List> _bytesByKey = {};

  static const String prefix = 'web_memory://';

  static String put(String filename, Uint8List bytes) {
    final key = '$prefix$filename';
    _bytesByKey[key] = bytes;
    return key;
  }

  static Uint8List? get(String key) => _bytesByKey[key];

  static bool contains(String key) => _bytesByKey.containsKey(key);

  static String filenameFromKey(String key) {
    if (key.startsWith(prefix)) {
      return key.substring(prefix.length);
    }
    return key;
  }

  static void remove(String key) => _bytesByKey.remove(key);
}
