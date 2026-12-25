import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/security/presentation/widgets/pin_entry.dart';

/// Asks for the PIN before a change of the lock. False when the user gave up.
Future<bool> askPin(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.texts.pinAsk),
        content: PinEntry(onRight: () => Navigator.pop(context, true)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.texts.cancel),
          ),
        ],
      ),
    ) ??
    false;

/// Lets the user choose a PIN, twice, and stores it.
Future<void> choosePin(BuildContext context) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => const _ChoosePin(),
);

class const _ChoosePin() extends StatefulWidget {
  @override
  State<_ChoosePin> createState() => _ChoosePinState();
}

class _ChoosePinState extends State<_ChoosePin> {
  String _first = '';
  String _second = '';
  bool _wasTried = false;
  bool _isSaving = false;
  String? _failure;

  Future<void> _save() async {
    setState(() => _wasTried = true);
    if (_first.length < pinLength || _first != _second || _isSaving) return;
    setState(() => _isSaving = true);
    final result = await context.read<AppLockCubit>().setPin(_first);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        setState(() {
          _isSaving = false;
          _failure = failureText(failure, context.texts);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return AlertDialog(
      scrollable: true,
      title: Text(texts.pinChoose),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSizes.medium,
        children: [
          Text(texts.pinChooseText),
          PinField(
            label: texts.pinNew,
            autofocus: true,
            error: _wasTried && _first.length < pinLength
                ? texts.pinTooShort(pinLength)
                : null,
            onChanged: (pin) => setState(() => _first = pin),
          ),
          PinField(
            label: texts.pinRepeat,
            error: _wasTried && _first != _second ? texts.pinDiffers : null,
            onChanged: (pin) => setState(() => _second = pin),
          ),
          if (_failure case final failure?)
            Text(failure, style: TextStyle(color: context.scheme.error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(texts.save),
        ),
      ],
    );
  }
}
