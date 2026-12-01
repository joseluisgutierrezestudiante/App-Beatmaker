import 'dart:io';

import 'package:audio_decoder/audio_decoder.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../storage/session_namespace.dart';

class ImportedAudioException implements Exception {
  const ImportedAudioException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImportedAudio {
  const ImportedAudio({
    required this.name,
    required this.wavPath,
    required this.playbackPath,
    required this.duration,
    required this.waveform,
  });

  final String name;
  final String wavPath;
  final String playbackPath;
  final Duration duration;
  final List<double> waveform;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'wavPath': wavPath,
      'playbackPath': playbackPath,
      'durationMs': duration.inMilliseconds,
      'waveform': waveform,
    };
  }

  static ImportedAudio? fromJson(Object? value) {
    if (value is! Map) return null;

    final name = value['name'];
    final wavPath = value['wavPath'];
    final playbackPath = value['playbackPath'];
    if (name is! String || wavPath is! String || playbackPath is! String) {
      return null;
    }

    final durationMs = value['durationMs'];
    final waveform = value['waveform'];

    return ImportedAudio(
      name: name,
      wavPath: wavPath,
      playbackPath: playbackPath,
      duration: Duration(milliseconds: durationMs is int ? durationMs : 0),
      waveform: waveform is List
          ? [
              for (final sample in waveform)
                if (sample is num) sample.toDouble(),
            ]
          : const [],
    );
  }
}

class ImportedAudioService {
  const ImportedAudioService._();

  static const List<String> supportedExtensions = [
    'mp3',
    'm4a',
    'wav',
    'ogg',
    'aac',
    'flac',
    'opus',
    'webm',
    'wma',
    'aiff',
  ];

  static const int maxImportBytes = 50 * 1024 * 1024;

  static Future<ImportedAudio> importFile({
    required String sourcePath,
    required String originalName,
    required bool keepOriginal,
    String? namespace,
  }) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const ImportedAudioException(
        'No se encontró el archivo seleccionado.',
      );
    }

    if (await source.length() > maxImportBytes) {
      throw const ImportedAudioException(
        'El archivo supera el límite de 50 MB.',
      );
    }

    final directory = await _audioDirectory(namespace);
    final base = _safeBaseName(originalName);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final wavPath =
        '${directory.path}${Platform.pathSeparator}${base}_$stamp.wav';

    var playbackPath = wavPath;
    try {
      if (keepOriginal) {
        playbackPath =
            '${directory.path}${Platform.pathSeparator}${base}_$stamp${_extension(originalName)}';
        await source.copy(playbackPath);
      }

      await AudioDecoder.convertToWav(
        sourcePath,
        wavPath,
        sampleRate: 44100,
        channels: 1,
        bitDepth: 16,
      );

      final info = await AudioDecoder.getAudioInfo(wavPath);
      var waveform = const <double>[];
      try {
        waveform = await AudioDecoder.getWaveform(wavPath, numberOfSamples: 96);
      } catch (error) {
        debugPrint('No se pudo calcular la forma de onda: $error');
        waveform = _fallbackWaveform();
      }

      return ImportedAudio(
        name: _displayName(originalName),
        wavPath: wavPath,
        playbackPath: playbackPath,
        duration: info.duration,
        waveform: waveform,
      );
    } on AudioConversionException catch (error) {
      await _deleteIfExists(wavPath);
      if (playbackPath != wavPath) {
        await _deleteIfExists(playbackPath);
      }
      debugPrint('No se pudo convertir el audio: $error');
      throw const ImportedAudioException(
        'No se pudo convertir el audio. Prueba con MP3, M4A o WAV.',
      );
    } catch (error) {
      await _deleteIfExists(wavPath);
      if (playbackPath != wavPath) {
        await _deleteIfExists(playbackPath);
      }
      rethrow;
    }
  }

  static Future<void> delete(ImportedAudio audio) async {
    await _deleteIfExists(audio.wavPath);
    if (audio.playbackPath != audio.wavPath) {
      await _deleteIfExists(audio.playbackPath);
    }
  }

  static bool exists(ImportedAudio audio) {
    if (!File(audio.wavPath).existsSync()) return false;
    if (audio.playbackPath != audio.wavPath &&
        !File(audio.playbackPath).existsSync()) {
      return false;
    }
    return true;
  }

  static Future<Directory> _audioDirectory(String? namespace) async {
    final documents = await getApplicationDocumentsDirectory();
    final base = Directory(
      '${documents.path}${Platform.pathSeparator}imported_audio',
    );
    final safe = safeSessionNamespace(namespace);
    final directory = safe == null
        ? base
        : Directory('${base.path}${Platform.pathSeparator}$safe');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  static Future<void> _deleteIfExists(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (error) {
      debugPrint('No se pudo borrar $path: $error');
    }
  }

  static String _extension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '.audio';

    final extension = name.substring(dot).toLowerCase();
    final clean = extension.replaceAll(RegExp(r'[^a-z0-9.]'), '');
    return clean.length > 1 ? clean : '.audio';
  }

  static String _displayName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Audio importado';

    final dot = trimmed.lastIndexOf('.');
    return dot > 0 ? trimmed.substring(0, dot) : trimmed;
  }

  static String _safeBaseName(String name) {
    final base = _displayName(name)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (base.isEmpty) return 'audio';
    return base.length > 40 ? base.substring(0, 40) : base;
  }

  static List<double> _fallbackWaveform() {
    return List<double>.generate(96, (index) {
      final value = (index * 37 + 11) % 100;
      return 0.18 + value / 160.0;
    });
  }
}
