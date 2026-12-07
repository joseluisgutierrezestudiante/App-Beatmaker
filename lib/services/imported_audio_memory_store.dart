import 'dart:typed_data';

class ImportedAudioMemoryStore {
  ImportedAudioMemoryStore._();

  static const String pathPrefix = 'memory-audio://';
  static final Map<String, Uint8List> _files = {};
  static int _nextId = 0;

  static String save(Uint8List bytes) {
    final path =
        '$pathPrefix${DateTime.now().microsecondsSinceEpoch}-${_nextId++}';
    _files[path] = bytes;
    return path;
  }

  static bool isMemoryPath(String path) => path.startsWith(pathPrefix);

  static Uint8List? read(String path) => _files[path];

  static bool exists(String path) => _files.containsKey(path);

  static void delete(String path) => _files.remove(path);
}
