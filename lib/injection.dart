import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/services/file_dialog.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/core/services/phone.dart';
import 'package:spendwise/core/services/phone_lock.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/services/screen_privacy.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/accounts/data/drift_account_repository.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/accounts/domain/archive_account.dart';
import 'package:spendwise/features/accounts/domain/correct_balance.dart';
import 'package:spendwise/features/accounts/domain/save_account.dart';
import 'package:spendwise/features/backup/data/drift_backup_repository.dart';
import 'package:spendwise/features/backup/data/drift_import_store.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/features/backup/domain/entry_exchange.dart';
import 'package:spendwise/features/backup/domain/erase_all_data.dart';
import 'package:spendwise/features/budgets/data/drift_budget_repository.dart';
import 'package:spendwise/features/budgets/domain/budget_alerts.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/features/budgets/domain/remove_budget.dart';
import 'package:spendwise/features/budgets/domain/set_budget_limit.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/archive_category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/categories/domain/save_category.dart';
import 'package:spendwise/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/features/goals/data/drift_goal_repository.dart';
import 'package:spendwise/features/goals/domain/add_contribution.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/features/goals/domain/save_goal.dart';
import 'package:spendwise/features/recurring/data/drift_recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/create_due_transactions.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/save_recurring.dart';
import 'package:spendwise/features/reports/data/drift_report_repository.dart';
import 'package:spendwise/features/reports/domain/report.dart';
import 'package:spendwise/features/security/data/argon_pin_hasher.dart';
import 'package:spendwise/features/security/data/secure_lock_store.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';
import 'package:spendwise/features/settings/data/drift_settings_repository.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/features/transactions/data/drift_transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';

/// The only list of "this interface, that class".
void configureDependencies(
  GetIt di, {
  required AppDatabase database,
  required Phone phone,
  required Clock now,
}) => di
  ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
  ..registerSingleton<PhotoStore>(phone.photos)
  ..registerSingleton<Notifications>(phone.notifications)
  ..registerSingleton<PhoneLock>(phone.lock)
  ..registerSingleton<ScreenPrivacy>(phone.privacy)
  ..registerSingleton<FileDialog>(phone.files)
  ..registerSingleton<Clock>(now)
  ..registerLazySingleton<SettingsRepository>(
    () => DriftSettingsRepository(di(), now),
  )
  ..registerLazySingleton<CategoryRepository>(
    () => DriftCategoryRepository(di(), now),
  )
  ..registerLazySingleton<TransactionRepository>(
    () => DriftTransactionRepository(di(), now),
  )
  ..registerLazySingleton<AccountRepository>(
    () => DriftAccountRepository(di(), di(), now),
  )
  ..registerLazySingleton<DashboardRepository>(
    () => DriftDashboardRepository(di(), di(), di(), di(), di(), now),
  )
  ..registerLazySingleton<BudgetRepository>(
    () => DriftBudgetRepository(di(), di(), now),
  )
  ..registerLazySingleton(() => SetBudgetLimit(di(), now, newId))
  ..registerLazySingleton(() => RemoveBudget(di()))
  ..registerLazySingleton(() => CheckBudgetAlerts(di()))
  ..registerLazySingleton<GoalRepository>(() => DriftGoalRepository(di(), now))
  ..registerLazySingleton(() => SaveGoal(di(), now, newId))
  ..registerLazySingleton(() => AddContribution(di(), di(), now, newId))
  ..registerLazySingleton<ReportRepository>(
    () => DriftReportRepository(di(), di(), now),
  )
  ..registerLazySingleton<RecurringRepository>(
    () => DriftRecurringRepository(di(), now, newId),
  )
  ..registerLazySingleton(() => ArchiveAccount(di(), now))
  ..registerLazySingleton(() => ArchiveCategory(di(), now))
  ..registerLazySingleton(() => SaveRecurring(di(), now, newId))
  ..registerLazySingleton(() => CreateDueTransactions(di(), now))
  ..registerLazySingleton(() => SaveAccount(di(), now, newId))
  ..registerLazySingleton(() => CorrectBalance(di(), di(), now, newId))
  ..registerLazySingleton(() => SaveCategory(di(), now, newId))
  ..registerLazySingleton(() => SaveTransaction(di(), now, newId))
  ..registerLazySingleton(
    () => AppLock(
      SecureLockStore(phone.secureStore, File('${phone.folder.path}/lock')),
      const ArgonPinHasher(),
      now,
    ),
  )
  ..registerLazySingleton<BackupRepository>(
    () => DriftBackupRepository(di(), di(), phone.folder, now),
  )
  ..registerLazySingleton(() => EraseAllData(di(), di()))
  ..registerLazySingleton(
    () => EntryExchange(
      di(),
      di(),
      di(),
      DriftImportStore(di(), now),
      // The backup cleans it up too.
      Directory('${phone.folder.path}/backup_work'),
      now,
      newId,
    ),
  );

/// Gives the route table what the pages need. A page itself never asks
/// `get_it`: its Cubit shows in the constructor what it uses.
Widget provideDependencies(GetIt di, {required Widget child}) =>
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PhotoStore>.value(value: di()),
        RepositoryProvider<Notifications>.value(value: di()),
        RepositoryProvider<PhoneLock>.value(value: di()),
        RepositoryProvider<ScreenPrivacy>.value(value: di()),
        RepositoryProvider<FileDialog>.value(value: di()),
        RepositoryProvider<Clock>.value(value: di()),
        RepositoryProvider<AppLock>.value(value: di()),
        RepositoryProvider<BackupRepository>.value(value: di()),
        RepositoryProvider<EraseAllData>.value(value: di()),
        RepositoryProvider<EntryExchange>.value(value: di()),
        RepositoryProvider<SettingsRepository>.value(value: di()),
        RepositoryProvider<CategoryRepository>.value(value: di()),
        RepositoryProvider<TransactionRepository>.value(value: di()),
        RepositoryProvider<AccountRepository>.value(value: di()),
        RepositoryProvider<DashboardRepository>.value(value: di()),
        RepositoryProvider<BudgetRepository>.value(value: di()),
        RepositoryProvider<SetBudgetLimit>.value(value: di()),
        RepositoryProvider<RemoveBudget>.value(value: di()),
        RepositoryProvider<CheckBudgetAlerts>.value(value: di()),
        RepositoryProvider<GoalRepository>.value(value: di()),
        RepositoryProvider<SaveGoal>.value(value: di()),
        RepositoryProvider<AddContribution>.value(value: di()),
        RepositoryProvider<ReportRepository>.value(value: di()),
        RepositoryProvider<RecurringRepository>.value(value: di()),
        RepositoryProvider<ArchiveAccount>.value(value: di()),
        RepositoryProvider<ArchiveCategory>.value(value: di()),
        RepositoryProvider<SaveRecurring>.value(value: di()),
        RepositoryProvider<CreateDueTransactions>.value(value: di()),
        RepositoryProvider<SaveAccount>.value(value: di()),
        RepositoryProvider<CorrectBalance>.value(value: di()),
        RepositoryProvider<SaveCategory>.value(value: di()),
        RepositoryProvider<SaveTransaction>.value(value: di()),
      ],
      child: child,
    );
