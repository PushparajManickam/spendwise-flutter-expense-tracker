import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/file_dialog.dart';
import 'package:spendwise/core/services/phone.dart';
import 'package:spendwise/core/services/phone_lock.dart';
import 'package:spendwise/core/services/screen_privacy.dart';
import 'package:spendwise/core/services/secure_store.dart';

import 'notifications.dart';
import 'photos.dart';

/// A phone without hardware. Its folder is deleted after the test.
class FakePhone {
  final Directory folder = temporaryFolder();
  final photos = FakePhotoStore();
  final notifications = FakeNotifications();
  final secureStore = FakeSecureStore();
  final lock = FakePhoneLock();
  final privacy = FakePrivacy();
  final files = FakeFileDialog();

  /// Says that there is a lock.
  File get lockFile => File('${folder.path}/lock');

  Phone get asPhone => Phone(
    folder: folder,
    photos: photos,
    notifications: notifications,
    secureStore: secureStore,
    lock: lock,
    privacy: privacy,
    files: files,
  );
}

Directory temporaryFolder() {
  final folder = Directory.systemTemp.createTempSync('spendwise');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

class FakeSecureStore implements SecureStore {
  String? text;
  bool isBroken = false;

  void _check() {
    if (isBroken) throw const SecureStoreFailed();
  }

  @override
  Future<String?> read() async {
    _check();
    return text;
  }

  @override
  Future<void> write(String text) async {
    _check();
    this.text = text;
  }

  /// Works again afterwards, like a phone that gets a new key.
  @override
  Future<void> delete() async {
    isBroken = false;
    text = null;
  }
}

class FakePhoneLock implements PhoneLock {
  bool biometrics = false;
  bool screenLock = false;

  /// What the person in front of the phone does.
  bool answer = true;
  int asked = 0;

  @override
  Future<bool> hasBiometrics() async => biometrics;
  @override
  Future<bool> hasScreenLock() async => screenLock;

  @override
  Future<bool> confirmBiometrics(String reason) async {
    asked++;
    return biometrics && answer;
  }

  @override
  Future<bool> confirmOwner(String reason) async {
    asked++;
    return screenLock && answer;
  }
}

class FakePrivacy implements ScreenPrivacy {
  bool isHidden = false;

  @override
  Future<void> hide({required bool isHidden}) async => this.isHidden = isHidden;
}

class FakeFileDialog implements FileDialog {
  /// The user gives up when it is false.
  bool goesOn = true;
  List<int>? saved;
  String? savedName;
  File? next;

  @override
  Future<Result<bool>> save(File file) async {
    if (!goesOn) return const Ok(false);
    savedName = file.uri.pathSegments.last;
    saved = file.readAsBytesSync();
    return const Ok(true);
  }

  @override
  Future<Result<File?>> open() async => Ok(goesOn ? next : null);
}
