import 'dart:developer';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/app_folder.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/utils/new_id.dart';

/// Uses the camera and the gallery of the phone. The only file that knows
/// the plugin.
final class const PhonePhotoStore(final Directory _folder)
    implements PhotoStore {
  static Future<PhotoStore> open() async {
    final folder = Directory('${(await appFolder()).path}/photos');
    return PhonePhotoStore(await folder.create(recursive: true));
  }

  /// Large enough to read a receipt, small enough for a backup.
  static const _longerSide = 1600.0;

  @override
  Future<Result<String?>> add(PhotoSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: switch (source) {
          PhotoSource.camera => ImageSource.camera,
          PhotoSource.gallery => ImageSource.gallery,
        },
        maxWidth: _longerSide,
        maxHeight: _longerSide,
        imageQuality: 85,
        // Without the place and the time, the app needs no permission.
        requestFullMetadata: false,
      );
      if (picked == null) return const Ok(null);
      final name = '${newId()}.jpg';
      // First under another name. So a copy that breaks off is never used.
      final copy = File('${_folder.path}/$name.part');
      await copy.writeAsBytes(await picked.readAsBytes(), flush: true);
      await copy.rename('${_folder.path}/$name');
      return Ok(name);
    } on PlatformException catch (error, stack) {
      log('Photo error ${error.code}', stackTrace: stack);
      return const Err(PhotoFailed());
    } on FileSystemException catch (error, stack) {
      final code = error.osError?.errorCode;
      log('Photo file error $code', stackTrace: stack);
      return Err(code == 28 ? const StorageFull() : const PhotoFailed());
    }
  }

  @override
  File fileOf(String name) => File('${_folder.path}/$name');

  @override
  Future<void> removeUnused(Future<Set<String>> Function() used) async {
    final files = await _folder.list().toList();
    final names = await used();
    for (final file in files.whereType<File>()) {
      if (!names.contains(file.uri.pathSegments.last)) await file.delete();
    }
  }
}
