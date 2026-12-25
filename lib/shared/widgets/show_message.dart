import 'package:material_ui/material_ui.dart';

/// A short message at the bottom. It replaces the one before.
void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
