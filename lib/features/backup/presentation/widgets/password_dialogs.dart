import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// Guessing is cheap with this kind of file, so a short one protects nothing.
const minPasswordLength = 10;

/// Asks how to protect a new backup. Null means that the user gave up.
Future<({String? password})?> choosePassword(BuildContext context) =>
    showDialog<({String? password})>(
      context: context,
      builder: (_) => const _ChoosePassword(),
    );

/// Asks for the password of a file. Null means that the user gave up.
Future<String?> askPassword(BuildContext context, {required bool isWrong}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _AskPassword(isWrong: isWrong),
    );

class const _PasswordField({
  required final String label,
  required final ValueChanged<String> onChanged,
  final String? error,
  final String? hint,
  final bool autofocus = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    autofocus: autofocus,
    decoration: InputDecoration(
      labelText: label,
      helperText: hint,
      helperMaxLines: 5,
      errorText: error,
      errorMaxLines: 5,
    ),
    onChanged: onChanged,
  );
}

class const _ChoosePassword() extends StatefulWidget {
  @override
  State<_ChoosePassword> createState() => _ChoosePasswordState();
}

class _ChoosePasswordState extends State<_ChoosePassword> {
  bool _isProtected = true;
  bool _wasTried = false;
  String _first = '';
  String _second = '';

  void _go() {
    setState(() => _wasTried = true);
    if (!_isProtected) return Navigator.pop(context, (password: null));
    if (_first.length < minPasswordLength || _first != _second) return;
    Navigator.pop(context, (password: _first));
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return AlertDialog(
      scrollable: true,
      title: Text(texts.backupSave),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSizes.medium,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(texts.withPassword),
            value: _isProtected,
            onChanged: (value) => setState(() => _isProtected = value),
          ),
          if (_isProtected) ...[
            Text(texts.passwordLost),
            _PasswordField(
              label: texts.password,
              hint: texts.passwordHint(minPasswordLength),
              error: _wasTried && _first.length < minPasswordLength
                  ? texts.passwordHint(minPasswordLength)
                  : null,
              onChanged: (text) => setState(() => _first = text),
            ),
            _PasswordField(
              label: texts.passwordRepeat,
              error: _wasTried && _first != _second
                  ? texts.passwordDiffers
                  : null,
              onChanged: (text) => setState(() => _second = text),
            ),
          ] else
            Text(texts.withoutPassword),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _go, child: Text(texts.backupContinue)),
      ],
    );
  }
}

class const _AskPassword({required final bool isWrong}) extends StatefulWidget {
  @override
  State<_AskPassword> createState() => _AskPasswordState();
}

class _AskPasswordState extends State<_AskPassword> {
  String _text = '';

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return AlertDialog(
      scrollable: true,
      title: Text(texts.passwordAsk),
      content: _PasswordField(
        label: texts.password,
        autofocus: true,
        error: widget.isWrong && _text.isEmpty ? texts.fileWrongPassword : null,
        onChanged: (text) => setState(() => _text = text),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: _text.isEmpty ? null : () => Navigator.pop(context, _text),
          child: Text(texts.backupOpen),
        ),
      ],
    );
  }
}
