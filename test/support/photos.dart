import 'dart:io';

import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/photo_store.dart';

/// Gives [next] as the answer of the camera and the gallery.
class FakePhotoStore implements PhotoStore {
  Result<String?> next = const Ok('photo.jpg');
  final List<PhotoSource> asked = [];

  /// What was in use at the start of the app.
  Set<String>? usedAtStart;

  @override
  Future<Result<String?>> add(PhotoSource source) async {
    asked.add(source);
    return next;
  }

  @override
  File fileOf(String name) => File('/nowhere/$name');

  @override
  Future<void> removeUnused(Future<Set<String>> Function() used) async =>
      usedAtStart = await used();
}
