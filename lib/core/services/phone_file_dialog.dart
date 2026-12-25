import 'dart:developer';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/file_dialog.dart';

/// The only file that knows the plugin for "Save as" and "Open".
final class const PhoneFileDialog() implements FileDialog {
  @override
  Future<Result<bool>> save(File file) => _run(
    () async =>
        await FlutterFileDialog.saveFile(
          params: SaveFileDialogParams(sourceFilePath: file.path),
        ) !=
        null,
  );

  @override
  Future<Result<File?>> open() => _run(() async {
    final path = await FlutterFileDialog.pickFile();
    return path == null ? null : File(path);
  });

  Future<Result<T>> _run<T>(Future<T> Function() work) async {
    try {
      return Ok(await work());
    } on PlatformException catch (error, stack) {
      log('File dialog failed: ${error.code}', stackTrace: stack);
      return const Err(BadFile(FileProblem.unreachable));
    } on MissingPluginException {
      return const Err(BadFile(FileProblem.unreachable));
    }
  }
}
