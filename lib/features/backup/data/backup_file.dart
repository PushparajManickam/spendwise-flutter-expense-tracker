import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:spendwise/core/constants/app_version.dart';
import 'package:spendwise/core/errors/failure.dart';

/// The file cannot be used, and why.
final class const BackupRefused(final FileProblem problem) implements Exception;

/// The first part of a backup. It says what else has to be there.
final class const BackupManifest({
  required final int databaseVersion,
  required final DateTime madeAt,

  /// The size of every other part.
  required final Map<String, int> parts,
}) {
  factory decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const BackupRefused(FileProblem.notABackup);
    }
    if (json case {'app': 'SpendWise', 'format': final int format}) {
      if (format > _format) throw const BackupRefused(FileProblem.tooNew);
      if (json
          case {
            'databaseVersion': final int databaseVersion,
            'madeAt': final String madeAt,
            'parts': final Map<String, dynamic> parts,
          }
          when DateTime.tryParse(madeAt) != null) {
        return BackupManifest(
          databaseVersion: databaseVersion,
          madeAt: DateTime.parse(madeAt),
          parts: {
            for (final MapEntry(:key, :value) in parts.entries)
              key: value is int
                  ? value
                  : throw const BackupRefused(FileProblem.damaged),
          },
        );
      }
      throw const BackupRefused(FileProblem.damaged);
    }
    throw const BackupRefused(FileProblem.notABackup);
  }

  static const name = 'manifest.json';
  static const _format = 1;

  String encode() => jsonEncode({
    'app': 'SpendWise',
    'format': _format,
    'appVersion': appVersion,
    'databaseVersion': databaseVersion,
    'madeAt': madeAt.toUtc().toIso8601String(),
    'parts': parts,
  });
}

const databasePart = 'data.sqlite';
const photoPart = 'photos/';

/// A photo has a plain name. So a part can never be written outside of the
/// folder it is unpacked into.
final _partName = RegExp(
  r'^(data\.sqlite|photos/[A-Za-z0-9_-][A-Za-z0-9._-]*)$',
);

/// Packs [files], which are named by their part.
void writeBackup(
  String target,
  BackupManifest manifest,
  Map<String, String> files, {
  String? password,
}) {
  final output = OutputFileStream(target);
  final zip = ZipEncoder(password: password)..startEncode(output);
  try {
    zip.add(ArchiveFile.string(BackupManifest.name, manifest.encode()));
    for (final MapEntry(key: part, value: path) in files.entries) {
      final input = InputFileStream(path);
      final file = ArchiveFile.stream(part, input);
      // Photos are compressed already.
      if (part.startsWith(photoPart)) file.compression = CompressionType.none;
      zip.add(file);
      input.closeSync();
    }
    zip.endEncode();
  } finally {
    output.closeSync();
  }
}

/// Reads every part and compares it with the manifest. With [unpackTo], the
/// parts are written there.
BackupManifest readBackup(
  String path, {
  required int newestVersion,
  String? password,
  String? unpackTo,
}) {
  final isZip = _startsLikeZip(path);
  if (!isZip) throw const BackupRefused(FileProblem.notABackup);
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(
      input,
      // Without this, one changed byte in a photo goes unnoticed.
      verify: true,
      password: password,
    );
    final found = archive.findFile(BackupManifest.name);
    if (found == null) throw const BackupRefused(FileProblem.notABackup);
    final manifest = BackupManifest.decode(
      utf8.decode(found.readBytes()!, allowMalformed: true),
    );
    if (manifest.databaseVersion > newestVersion) {
      throw const BackupRefused(FileProblem.tooNew);
    }
    if (!manifest.parts.containsKey(databasePart)) {
      throw const BackupRefused(FileProblem.damaged);
    }
    for (final MapEntry(key: part, value: size) in manifest.parts.entries) {
      final file = archive.findFile(part);
      final bytes = _partName.hasMatch(part) ? file?.readBytes() : null;
      if (bytes == null || bytes.length != size) {
        throw const BackupRefused(FileProblem.damaged);
      }
      if (unpackTo != null) {
        File('$unpackTo/$part')
          ..createSync(recursive: true)
          ..writeAsBytesSync(bytes, flush: true);
      }
    }
    return manifest;
  } on ArchivePasswordException {
    throw BackupRefused(
      password == null ? FileProblem.passwordNeeded : FileProblem.wrongPassword,
    );
  } on BackupRefused {
    rethrow;
  } on FileSystemException {
    rethrow; // The phone is full, for example.
    // Damaged data can cause any error in the reader of the package.
    // ignore: avoid_catches_without_on_clauses
  } catch (_) {
    throw const BackupRefused(FileProblem.damaged);
  } finally {
    input.closeSync();
  }
}

bool _startsLikeZip(String path) {
  final file = File(path).openSync();
  try {
    final start = file.readSync(4);
    return start.length == 4 &&
        start[0] == 0x50 &&
        start[1] == 0x4b &&
        start[2] == 3 &&
        start[3] == 4;
  } finally {
    file.closeSync();
  }
}
