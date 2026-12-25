import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';
import 'package:spendwise/core/services/photo_store.dart';

/// Works with real files. Only the plugin's side on the phone is replaced.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('plugins.flutter.io/image_picker');
  late Directory folder;
  late PhonePhotoStore store;
  final asked = <Object?>[];

  void answer(Object? Function() give) =>
      messenger.setMockMethodCallHandler(channel, (call) async {
        asked.add(call.arguments);
        return give();
      });

  setUp(() {
    folder = Directory.systemTemp.createTempSync('spendwise');
    Directory('${folder.path}/photos').createSync();
    store = PhonePhotoStore(Directory('${folder.path}/photos'));
    asked.clear();
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    folder.deleteSync(recursive: true);
  });

  test('B7: the app keeps its own copy, and leaves the original', () async {
    final original = File('${folder.path}/receipt.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    answer(() => original.path);
    final result = await store.add(PhotoSource.gallery);
    final name = (result as Ok<String?>).value!;
    expect(store.fileOf(name).readAsBytesSync(), [1, 2, 3]);
    expect(original.existsSync(), isTrue);
    expect(asked.single, containsPair('maxWidth', 1600));
    expect(asked.single, containsPair('maxHeight', 1600));
    // No half copy is left.
    expect(Directory('${folder.path}/photos').listSync(), hasLength(1));
  });

  test('going back without a photo is not an error', () async {
    answer(() => null);
    expect(
      await store.add(PhotoSource.camera),
      isA<Ok<String?>>().having((ok) => ok.value, 'value', isNull),
    );
  });

  for (final (name, give) in [
    (
      'no permission',
      () => throw PlatformException(code: 'camera_access_denied'),
    ),
    ('a file that is gone', () => '/nowhere/x.jpg'),
  ]) {
    test('$name becomes a failure', () async {
      answer(give);
      expect(
        await store.add(PhotoSource.camera),
        isA<Err<String?>>().having((e) => e.failure, '', isA<PhotoFailed>()),
      );
    });
  }

  test('only files that no entry uses are deleted', () async {
    for (final name in ['used.jpg', 'old.jpg', 'half.jpg.part']) {
      store.fileOf(name).writeAsBytesSync([1]);
    }
    await store.removeUnused(() async {
      // Added while the app is still counting.
      store.fileOf('new.jpg').writeAsBytesSync([1]);
      return {'used.jpg'};
    });
    final left = Directory('${folder.path}/photos').listSync();
    expect(
      {for (final file in left) file.uri.pathSegments.last},
      {'used.jpg', 'new.jpg'},
    );
  });
}
