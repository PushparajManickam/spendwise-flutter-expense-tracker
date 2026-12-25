import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// Says that something was deleted and offers to bring it back. The message
/// can outlive the page that shows it.
void showUndo(
  BuildContext context, {
  required String text,
  required Future<Result<void>> Function() onUndo,
}) {
  final texts = context.texts;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 8),
        // With a screen reader, finding the button takes longer.
        persist: MediaQuery.accessibleNavigationOf(context),
        action: SnackBarAction(
          label: texts.undo,
          onPressed: () async {
            if (await onUndo() case Err(:final failure)) {
              messenger.showSnackBar(
                SnackBar(content: Text(failureText(failure, texts))),
              );
            }
          },
        ),
      ),
    );
}
