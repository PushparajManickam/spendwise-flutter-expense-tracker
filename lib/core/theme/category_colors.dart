import 'package:material_ui/material_ui.dart';

/// The colours a category can have, for the light and the dark theme. The
/// database stores the name. A test checks that each can be seen on a sheet.
const Map<String, (Color light, Color dark)> categoryColors = {
  'orange': (Color(0xFFB4540A), Color(0xFFFFB074)),
  'yellow': (Color(0xFF8A6D00), Color(0xFFF2D06B)),
  'lime': (Color(0xFF5F7A12), Color(0xFFC5DB78)),
  'green': (Color(0xFF2E7D32), Color(0xFF81C995)),
  'teal': (Color(0xFF00796B), Color(0xFF78D3C8)),
  'blue': (Color(0xFF1565C0), Color(0xFF8AB4F8)),
  'indigo': (Color(0xFF3949AB), Color(0xFFB3BCF5)),
  'purple': (Color(0xFF7B1FA2), Color(0xFFD7AEFB)),
  'pink': (Color(0xFFC2185B), Color(0xFFF8A5C8)),
  'red': (Color(0xFFC62828), Color(0xFFFF9A92)),
  'brown': (Color(0xFF795548), Color(0xFFD2B29E)),
  'grey': (Color(0xFF5F6368), Color(0xFFC3C7CF)),
};

/// The colour for the theme that is shown. An unknown name becomes grey.
Color categoryColor(String name, Brightness brightness) {
  final (light, dark) = categoryColors[name] ?? categoryColors['grey']!;
  return brightness == Brightness.light ? light : dark;
}
