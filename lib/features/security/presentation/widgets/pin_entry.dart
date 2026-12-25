import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/shared/widgets/busy_bar.dart';

/// A field for six digits. They are never shown.
class const PinField({
  required final String label,
  required final ValueChanged<String> onChanged,
  final TextEditingController? controller,
  final FocusNode? focusNode,
  final String? error,
  final bool autofocus = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focusNode,
    autofocus: autofocus,
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    enableInteractiveSelection: false,
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(pinLength),
    ],
    decoration: InputDecoration(
      labelText: label,
      errorText: error,
      errorMaxLines: 5,
    ),
    onChanged: onChanged,
  );
}

/// Asks for the PIN and checks it after the last digit. After too many wrong
/// attempts it says how long to wait.
class const PinEntry({final VoidCallback? onRight, super.key})
    extends StatefulWidget {
  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  late final AppLockCubit _cubit = context.read();
  late final Clock _now = context.read();
  Timer? _tick;
  DateTime? _until;
  bool _isWrong = false;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      _cubit.blockedUntil().then((until) {
        if (mounted) setState(() => _wait(until));
      }),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _wait(DateTime? until) {
    _until = until;
    _tick?.cancel();
    if (until == null) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        if (!_now().isBefore(until)) _wait(null);
      });
    });
  }

  Future<void> _check(String pin) async {
    if (pin.length < pinLength) {
      if (_isWrong && pin.isNotEmpty) setState(() => _isWrong = false);
      return;
    }
    if (_isChecking) return;
    setState(() => _isChecking = true);
    final answer = await _cubit.enter(pin);
    if (answer is PinRight) widget.onRight?.call();
    if (!mounted) return;
    _text.clear();
    setState(() {
      _isChecking = false;
      _isWrong = answer is PinWrong;
      _wait(answer is PinWrong ? answer.until : null);
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final left = _until?.difference(_now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (left == null)
          PinField(
            label: texts.pin,
            controller: _text,
            focusNode: _focus,
            autofocus: true,
            error: _isWrong ? texts.pinWrong : null,
            onChanged: _check,
          )
        else
          Text(
            left.inSeconds < 60
                ? texts.pinWaitSeconds(left.inSeconds + 1)
                : texts.pinWaitMinutes(left.inMinutes + 1),
            style: context.textStyles.bodyLarge,
          ),
        BusyBar(isBusy: _isChecking),
      ],
    );
  }
}
