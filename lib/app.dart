import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app_jobs.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/week_start.dart';
import 'package:spendwise/core/routing/app_router.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/widgets/message_view.dart';

/// Theme, language and router.
class const SpendWiseApp({
  required final SettingsRepository settings,
  required final AppSettings firstSettings,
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

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SettingsCubit(widget.settings, widget.firstSettings),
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
        builder: (_, child) => AppJobs(router: _router, child: child!),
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
