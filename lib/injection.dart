import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/accounts/data/drift_account_repository.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/accounts/domain/archive_account.dart';
import 'package:spendwise/features/accounts/domain/correct_balance.dart';
import 'package:spendwise/features/accounts/domain/save_account.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/archive_category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/categories/domain/save_category.dart';
import 'package:spendwise/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/features/recurring/data/drift_recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/create_due_transactions.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/save_recurring.dart';
import 'package:spendwise/features/settings/data/drift_settings_repository.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/features/transactions/data/drift_transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';

/// The only list of "this interface, that class".
void configureDependencies(
  GetIt di, {
  required AppDatabase database,
  required PhotoStore photos,
  required Notifications notifications,
  required Clock now,
}) => di
  ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
  ..registerSingleton<PhotoStore>(photos)
  ..registerSingleton<Notifications>(notifications)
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
    () => DriftDashboardRepository(di(), di(), di(), di(), now),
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
  ..registerLazySingleton(() => SaveTransaction(di(), now, newId));

/// Gives the route table what the pages need. A page itself never asks
/// `get_it`: its Cubit shows in the constructor what it uses.
Widget provideDependencies(GetIt di, {required Widget child}) =>
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<PhotoStore>.value(value: di()),
        RepositoryProvider<Notifications>.value(value: di()),
        RepositoryProvider<Clock>.value(value: di()),
        RepositoryProvider<SettingsRepository>.value(value: di()),
        RepositoryProvider<CategoryRepository>.value(value: di()),
        RepositoryProvider<TransactionRepository>.value(value: di()),
        RepositoryProvider<AccountRepository>.value(value: di()),
        RepositoryProvider<DashboardRepository>.value(value: di()),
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
