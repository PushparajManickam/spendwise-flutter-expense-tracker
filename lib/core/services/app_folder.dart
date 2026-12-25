import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The private folder of the app. Other apps cannot read it.
Future<Directory> appFolder() => getApplicationSupportDirectory();
