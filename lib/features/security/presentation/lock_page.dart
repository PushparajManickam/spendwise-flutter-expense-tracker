import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/security/presentation/widgets/pin_dialogs.dart';
import 'package:spendwise/features/security/presentation/widgets/pin_entry.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// What everybody sees while the app is locked.
class const LockPage({
  required final Future<void> Function() onErase,
  super.key,
}) extends StatefulWidget {
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  late final AppLockCubit _cubit = context.read();

  @override
  void initState() {
    super.initState();
    if (_cubit.state.useBiometrics) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_useBiometrics());
      });
    }
  }

  Future<void> _useBiometrics() =>
      _cubit.openWithBiometrics(context.texts.openReason);

  /// There is no back door: either the phone knows this person, or the data
  /// goes.
  Future<void> _forgotten() async {
    final texts = context.texts;
    final isOwner = await _cubit.confirmOwner(texts.newPinReason);
    if (!mounted) return;
    if (isOwner ?? false) return await choosePin(context);
    if (isOwner != null) return;
    final yes = await askBefore(
      context,
      title: texts.eraseTitle,
      text: texts.pinForgottenText,
      action: texts.eraseAction,
    );
    if (yes) await widget.onErase();
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: PageBody(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.large),
                child: BlocBuilder<AppLockCubit, AppLockState>(
                  builder: (context, state) => Column(
                    spacing: AppSizes.medium,
                    children: [
                      const Icon(Icons.lock_outline, size: AppSizes.touch),
                      Semantics(
                        header: true,
                        child: Text(
                          texts.lockedTitle,
                          textAlign: TextAlign.center,
                          style: context.textStyles.headlineSmall,
                        ),
                      ),
                      if (state.status == LockStatus.unreadable) ...[
                        Text(texts.lockUnreadable, textAlign: TextAlign.center),
                        FilledButton(
                          onPressed: _forgotten,
                          child: Text(texts.pinChoose),
                        ),
                      ] else ...[
                        const PinEntry(),
                        if (state.useBiometrics)
                          OutlinedButton.icon(
                            onPressed: _useBiometrics,
                            icon: const Icon(Icons.fingerprint),
                            label: Text(texts.useBiometrics),
                          ),
                        TextButton(
                          onPressed: _forgotten,
                          child: Text(texts.pinForgotten),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
