import 'package:spendwise/core/services/app_folder.dart';
import 'package:spendwise/core/services/phone.dart';
import 'package:spendwise/core/services/phone_file_dialog.dart';
import 'package:spendwise/core/services/phone_notifications.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';
import 'package:spendwise/core/services/phone_secure_store.dart';
import 'package:spendwise/core/services/plugin_phone_lock.dart';
import 'package:spendwise/core/services/screen_privacy.dart';

/// The services with the real plugins.
Future<Phone> openPhone() async => Phone(
  folder: await appFolder(),
  photos: await PhonePhotoStore.open(),
  notifications: PhoneNotifications.forThisSystem(),
  secureStore: const PhoneSecureStore(),
  lock: PluginPhoneLock(),
  privacy: const PhoneScreenPrivacy(),
  files: const PhoneFileDialog(),
);
