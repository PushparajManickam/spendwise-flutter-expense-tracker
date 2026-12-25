import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/injection.dart';

/// Starts the app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // First, so that nothing after it can fail unseen.
  FlutterError.onError = (details) => kDebugMode
      ? FlutterError.presentError(details)
      : _report(details.exception, details.stack);
  PlatformDispatcher.instance.onError = (error, stack) {
    _report(error, stack);
    return true; // Handled. Anything else could end the app.
  };
  await startApp(openDatabase);
}

/// Opens the database, connects the parts and shows the app. If that fails,
/// it shows a page with "Try again", and leaves the data as it is.
Future<void> startApp(
  Future<AppDatabase> Function() open, {
  void Function(Widget app) show = runApp,
}) async {
  final di = GetIt.instance;
  try {
    configureDependencies(di, database: await open(), now: DateTime.now);
    final settings = di<SettingsRepository>();
    // The first query creates or opens the file. Reading before the first
    // picture also means that the app never appears in the wrong theme.
    final first = await settings.watch().first;
    show(SpendWiseApp(settings: settings, firstSettings: first));
  } on Object catch (error, stack) {
    _report(error, stack);
    await di.reset(); // Closes the database too.
    show(StartFailedApp(onTryAgain: () => startApp(open, show: show)));
  }
}

/// Outside of development it writes only the kind of the error. The message
/// could contain a note or an amount.
void _report(Object error, StackTrace? stack) => debugPrint(
  'Unexpected error: ${kDebugMode ? error : error.runtimeType}\n$stack',
);
