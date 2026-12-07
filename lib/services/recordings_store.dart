import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'imported_audio_memory_store.dart';
import '../storage/session_namespace.dart';

class RecordedSample {
  const RecordedSample({
    required this.path,
    required this.name,
    required this.recordedAt,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final DateTime recordedAt;
  final int sizeBytes;

  String get label {
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Grabación ${two(recordedAt.day)}/${two(recordedAt.month)} '
        '${two(recordedAt.hour)}:${two(recordedAt.minute)}:'
        '${two(recordedAt.second)}';
  }

  String get sizeLabel {
    final kilobytes = sizeBytes / 1024;
    if (kilobytes < 1024) return '${kilobytes.toStringAsFixed(0)} KB';
    return '${(kilobytes / 1024).toStringAsFixed(1)} MB';
  }
}

class RecordingsStore {
  RecordingsStore({
    Future<Directory> Function()? directoryProvider,
    String? namespace,
    bool? isWeb,
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory,
       _namespace = safeSessionNamespace(namespace),
       _isWeb = isWeb ?? kIsWeb;

  static const String folderName = 'recordings';
  static final Map<String, Map<String, RecordedSample>> _webSamples = {};

  final Future<Directory> Function() _directoryProvider;
  final String? _namespace;
  final bool _isWeb;

  Map<String, RecordedSample> get _sessionWebSamples =>
      _webSamples.putIfAbsent(_namespace ?? 'default', () => {});

  Future<Directory> _folder() async {
    final documents = await _directoryProvider();
    final base = Directory(
      '${documents.path}${Platform.pathSeparator}$folderName',
    );

    if (_namespace == null) {
      if (!await base.exists()) {
        await base.create(recursive: true);
      }
      return base;
    }

    final folder = Directory(
      '${base.path}${Platform.pathSeparator}$_namespace',
    );
    if (!await folder.exists()) {
      await folder.create(recursive: true);
      await _migrateLegacy(base, folder);
    }
    return folder;
  }

  Future<void> _migrateLegacy(Directory source, Directory target) async {
    try {
      if (!await source.exists()) return;

      await for (final entity in source.list()) {
        if (entity is! File || !entity.path.toLowerCase().endsWith('.wav')) {
          continue;
        }

        final name = entity.uri.pathSegments.last;
        final destination = File(
          '${target.path}${Platform.pathSeparator}$name',
        );
        if (await destination.exists()) continue;
        await entity.rename(destination.path);
      }
    } catch (error) {
      debugPrint('No se pudieron migrar las grabaciones: $error');
    }
  }

  Future<String> newTemporaryPath() async {
    final temp = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return '${temp.path}${Platform.pathSeparator}beatmaker-$stamp.wav';
  }

  Future<RecordedSample> saveBytes(Uint8List wavBytes) async {
    if (wavBytes.isEmpty) {
      throw const FormatException('La grabación no contiene audio.');
    }
    final path = ImportedAudioMemoryStore.save(wavBytes);
    final sample = RecordedSample(
      path: path,
      name: 'grabacion-${DateTime.now().millisecondsSinceEpoch}.wav',
      recordedAt: DateTime.now(),
      sizeBytes: wavBytes.length,
    );
    _sessionWebSamples[path] = sample;
    return sample;
  }

  Future<RecordedSample> saveTemporary(String temporaryPath) async {
    final source = File(temporaryPath);
    if (!await source.exists()) {
      throw FileSystemException(
        'La grabación temporal no existe.',
        temporaryPath,
      );
    }

    final folder = await _folder();
    final target = await _uniqueFile(folder);
    final saved = await source.copy(target.path);
    try {
      await source.delete();
    } catch (_) {}

    final stat = await saved.stat();
    return RecordedSample(
      path: saved.path,
      name: target.uri.pathSegments.last,
      recordedAt: stat.modified,
      sizeBytes: stat.size,
    );
  }

  Future<List<RecordedSample>> list() async {
    if (_isWeb) {
      final samples = _sessionWebSamples.values.toList()
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      return samples;
    }

    final folder = await _folder();
    final samples = <RecordedSample>[];

    await for (final entity in folder.list()) {
      if (entity is! File || !entity.path.toLowerCase().endsWith('.wav')) {
        continue;
      }

      try {
        final stat = await entity.stat();
        samples.add(
          RecordedSample(
            path: entity.path,
            name: entity.uri.pathSegments.last,
            recordedAt: stat.modified,
            sizeBytes: stat.size,
          ),
        );
      } catch (_) {}
    }

    samples.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return samples;
  }

  Future<void> delete(RecordedSample sample) async {
    if (ImportedAudioMemoryStore.isMemoryPath(sample.path)) {
      _sessionWebSamples.remove(sample.path);
      ImportedAudioMemoryStore.delete(sample.path);
      return;
    }

    final file = File(sample.path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> _uniqueFile(Directory folder) async {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    final base =
        'grabacion-${now.year}${two(now.month)}${two(now.day)}'
        '-${two(now.hour)}${two(now.minute)}${two(now.second)}';
    var candidate = File('${folder.path}${Platform.pathSeparator}$base.wav');
    var index = 1;
    while (await candidate.exists()) {
      candidate = File(
        '${folder.path}${Platform.pathSeparator}$base-$index.wav',
      );
      index++;
    }
    return candidate;
  }
}
