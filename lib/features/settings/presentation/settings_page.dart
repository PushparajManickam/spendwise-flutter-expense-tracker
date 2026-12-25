import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';

class const SettingsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (state.failure case final failure?) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(failureText(failure, texts))),
            );
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(texts.settingsTitle)),
        body: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.page,
                    AppSizes.medium,
                    AppSizes.page,
                    AppSizes.small,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      texts.themeTitle,
                      style: context.textStyles.titleMedium,
                    ),
                  ),
                ),
                RadioGroup(
                  groupValue: state.settings.theme,
                  onChanged: (theme) =>
                      context.read<SettingsCubit>().changeTheme(theme!),
                  child: Column(
                    children: [
                      for (final (theme, label) in [
                        (ThemeChoice.system, texts.themeSystem),
                        (ThemeChoice.light, texts.themeLight),
                        (ThemeChoice.dark, texts.themeDark),
                      ])
                        RadioListTile(value: theme, title: Text(label)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
