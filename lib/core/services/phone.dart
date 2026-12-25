import 'dart:io';

import 'package:spendwise/core/services/file_dialog.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/core/services/phone_lock.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/services/screen_privacy.dart';
import 'package:spendwise/core/services/secure_store.dart';

/// Everything that needs a real phone. A test replaces all of it at once.
final class const Phone({
  /// The private folder of the app.
  required final Directory folder,
  required final PhotoStore photos,
  required final Notifications notifications,
  required final SecureStore secureStore,
  required final PhoneLock lock,
  required final ScreenPrivacy privacy,
  required final FileDialog files,
});
