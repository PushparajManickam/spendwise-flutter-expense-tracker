import 'dart:io';

import 'package:spendwise/core/errors/result.dart';

enum PhotoSource { camera, gallery }

/// The photo files of the app. The database knows only their names.
abstract interface class PhotoStore {
  /// Lets the user take or choose a photo and keeps a copy of it. Gives back
  /// the name, or null when the user changed their mind.
  Future<Result<String?>> add(PhotoSource source);

  /// The file of a photo. It can be missing.
  File fileOf(String name);

  /// Deletes every file that is not in use. [used] is asked after the files
  /// are listed, so a photo that is added meanwhile is safe.
  Future<void> removeUnused(Future<Set<String>> Function() used);
}
