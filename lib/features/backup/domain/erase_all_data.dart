import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

/// Deletes everything, the PIN too. The reminders follow by themselves,
/// because the app watches the recurring transactions.
final class const EraseAllData(
  final BackupRepository _backups,
  final AppLock _lock,
) {
  Future<Result<void>> call() async {
    final result = await _backups.eraseAll();
    // Second. If deleting fails, the lock still protects the data.
    if (result is Ok) await _lock.turnOff();
    return result;
  }
}
