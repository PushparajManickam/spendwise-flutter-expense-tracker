import 'package:drift/drift.dart';
import 'package:spendwise/core/database/first_data.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'tables.drift'})
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // One database transaction, with the version number in it. If the phone
    // stops the app during its first start, the next start begins with an
    // empty file again. Drift alone would leave half of the tables behind and
    // then fail at every start.
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await addFirstData(this);
      await customStatement('PRAGMA user_version = $schemaVersion');
    }),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
