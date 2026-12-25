import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app_jobs.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/week_start.dart';
import 'package:spendwise/core/routing/app_router.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/backup/domain/erase_all_data.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/security/presentation/app_lock_gate.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// Theme, language and router.
class const SpendWiseApp({
  required final SettingsRepository settings,
  required final AppSettings firstSettings,
  required final StoredLock firstLock,
  super.key,
}) extends StatefulWidget {
  @override
  State<SpendWiseApp> createState() => _SpendWiseAppState();
}

class _SpendWiseAppState extends State<SpendWiseApp> {
  final GoRouter _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  /// Only for the lock. The settings have their own way.
  Future<void> _eraseAll(BuildContext context) async {
    final lock = context.read<AppLockCubit>();
    final result = await context.read<EraseAllData>()();
    _router.go(Routes.home);
    await lock.refresh();
    if (result case Err(:final failure) when context.mounted) {
      showMessage(context, failureText(failure, context.texts));
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => SettingsCubit(widget.settings, widget.firstSettings),
      ),
      BlocProvider(
        create: (context) => AppLockCubit(
          context.read(),
          context.read(),
          context.read(),
          context.read(),
          widget.firstLock,
        ),
      ),
    ],
    child: BlocSelector<SettingsCubit, SettingsState, (ThemeChoice, int)>(
      selector: (state) => (state.settings.theme, state.settings.weekStartDay),
      builder: (context, settings) => MaterialApp.router(
        onGenerateTitle: (context) => context.texts.appName,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: switch (settings.$1) {
          ThemeChoice.system => ThemeMode.system,
          ThemeChoice.light => ThemeMode.light,
          ThemeChoice.dark => ThemeMode.dark,
        },
        localizationsDelegates: [
          WeekStart(settings.$2),
          ...AppLocalizations.localizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: _router,
        builder: (context, child) => AppLockGate(
          onErase: () => _eraseAll(context),
          child: AppJobs(router: _router, child: child!),
        ),
      ),
    ),
  );
}

/// Shown when the database cannot be opened. It has no router and no
/// settings, because both need the database.
class const StartFailedApp({
  required final Future<void> Function() onTryAgain,
  super.key,
}) extends StatefulWidget {
  @override
  State<StartFailedApp> createState() => _StartFailedAppState();
}

class _StartFailedAppState extends State<StartFailedApp> {
  bool _trying = false;

  Future<void> _tryAgain() async {
    setState(() => _trying = true);
    await widget.onTryAgain();
    if (mounted) setState(() => _trying = false);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => context.texts.appName,
    theme: lightTheme,
    darkTheme: darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => Scaffold(
        body: MessageView(
          title: context.texts.startFailedTitle,
          text: context.texts.startFailedText,
          action: context.texts.tryAgain,
          onAction: _trying ? null : _tryAgain,
          isProblem: true,
        ),
      ),
    ),
  );
}
