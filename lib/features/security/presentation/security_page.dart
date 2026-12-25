import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/security/presentation/widgets/pin_dialogs.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// The settings of the app lock. With a lock, every change asks for the PIN.
class const SecurityPage({super.key}) extends StatelessWidget {
  Future<void> _turn(BuildContext context, {required bool isOn}) async {
    if (isOn) return await choosePin(context);
    final cubit = context.read<AppLockCubit>();
    if (await askPin(context)) await cubit.turnOff();
  }

  Future<void> _changePin(BuildContext context) async {
    if (await askPin(context) && context.mounted) await choosePin(context);
  }

  Future<void> _turnBiometrics(
    BuildContext context, {
    required bool isOn,
  }) async {
    final cubit = context.read<AppLockCubit>();
    final texts = context.texts;
    if (isOn && !await cubit.hasBiometrics()) {
      if (context.mounted) showMessage(context, texts.noBiometrics);
      return;
    }
    if (!context.mounted || !await askPin(context)) return;
    final result = await cubit.setBiometrics(
      isOn: isOn,
      reason: texts.openReason,
    );
    if (result case Err(:final failure) when context.mounted) {
      showMessage(context, failureText(failure, texts));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Scaffold(
      appBar: AppBar(title: Text(texts.securityTitle)),
      body: BlocBuilder<AppLockCubit, AppLockState>(
        builder: (context, state) => PageBody(
          child: ListView(
            children: [
              SwitchListTile(
                title: Text(texts.appLock),
                subtitle: Text(texts.appLockHint),
                value: state.isOn,
                onChanged: (isOn) => _turn(context, isOn: isOn),
              ),
              if (state.isOn) ...[
                SwitchListTile(
                  title: Text(texts.biometrics),
                  subtitle: Text(texts.biometricsHint),
                  value: state.useBiometrics,
                  onChanged: (isOn) => _turnBiometrics(context, isOn: isOn),
                ),
                ItemRow(
                  title: texts.pinChange,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _changePin(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
