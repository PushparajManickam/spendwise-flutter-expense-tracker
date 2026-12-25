import 'dart:io';

import 'package:spendwise/core/errors/result.dart';

/// "Save as" and "Open" of the phone. The user sees and chooses the place, so
/// the app needs no permission for files.
abstract interface class FileDialog {
  /// False when the user changed their mind.
  Future<Result<bool>> save(File file);

  /// A copy of the chosen file, which the caller deletes. Null when the user
  /// changed their mind.
  Future<Result<File?>> open();
}
