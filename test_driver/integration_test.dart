import 'package:integration_test/integration_test_driver.dart';

/// Lets `flutter drive` run a test of the folder `integration_test` in a
/// profile build. `flutter test` knows only the debug build.
Future<void> main() => integrationDriver();
