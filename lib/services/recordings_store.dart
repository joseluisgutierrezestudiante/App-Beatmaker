import 'dart:io';

import 'package:path_provider/path_provider.dart';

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
  RecordingsStore({Future<Directory> Function()? directoryProvider})
    : _directoryProvider =
          directoryProvider ?? getApplicationDocumentsDirectory;

  static const String folderName = 'recordings';

  final Future<Directory> Function() _directoryProvider;

  Future<Directory> _folder() async {
    final documents = await _directoryProvider();
    final folder = Directory(
      '${documents.path}${Platform.pathSeparator}$folderName',
    );
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  Future<String> newTemporaryPath() async {
    final temp = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return '${temp.path}${Platform.pathSeparator}beatmaker-$stamp.wav';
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
