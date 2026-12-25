import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// Asks before something that cannot be undone, or that changes a lot.
///
/// Only a tap on [action] means yes. The back button and a tap beside the
/// question mean no. [action] names what happens, for example
/// "Delete account", and never just "OK".
Future<bool> askBefore(
  BuildContext context, {
  required String title,
  required String text,
  required String action,
  bool isDanger = true,

  /// A better idea, offered beside the action. It counts as no.
  (String, VoidCallback)? instead,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.texts.cancel),
        ),
        if (instead case (final label, final onTap)?)
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
              onTap();
            },
            child: Text(label),
          ),
        FilledButton(
          style: isDanger
              ? FilledButton.styleFrom(
                  backgroundColor: context.scheme.error,
                  foregroundColor: context.scheme.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}
