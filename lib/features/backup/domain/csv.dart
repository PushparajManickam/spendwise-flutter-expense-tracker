/// Reads and writes tables as RFC 4180 describes them: a comma between the
/// fields, and quotes around a field that contains a comma, a quote or a line
/// break.
library;

/// A spreadsheet could run a text that begins like this as a formula.
final _risky = RegExp(r"^[=+\-@'\t\r\n]");
final _needsQuotes = RegExp('[",\r\n]');

String writeCsv(Iterable<List<String>> rows) => [
  // Without this mark, Excel shows ₹ and Indian scripts wrongly.
  '\uFEFF',
  for (final row in rows) '${row.map(_write).join(',')}\r\n',
].join();

String _write(String field) {
  final safe = _risky.hasMatch(field) ? "'$field" : field;
  return _needsQuotes.hasMatch(safe) ? '"${safe.replaceAll('"', '""')}"' : safe;
}

typedef CsvRow = ({int line, List<String> fields});

/// All rows that are not empty, with the line on which each begins. Null when
/// a quote is never closed.
List<CsvRow>? readCsv(String text) {
  final rows = <CsvRow>[];
  var fields = <String>[];
  final field = StringBuffer();
  var isQuoted = false;
  var line = 1;
  var start = 1;

  void endField() {
    final value = field.toString();
    fields.add(
      value.length > 1 && value[0] == "'" && _risky.hasMatch(value.substring(1))
          ? value.substring(1)
          : value,
    );
    field.clear();
  }

  void endRow() {
    endField();
    if (fields.any((value) => value.trim().isNotEmpty)) {
      rows.add((line: start, fields: fields));
    }
    fields = [];
    start = line;
  }

  for (var i = text.startsWith('\uFEFF') ? 1 : 0; i < text.length; i++) {
    final char = text[i];
    if (char == '\n') line++;
    switch (char) {
      case '"' when !isQuoted && field.isEmpty:
        isQuoted = true;
      case '"' when isQuoted && i + 1 < text.length && text[i + 1] == '"':
        field.write('"');
        i++;
      case '"' when isQuoted:
        isQuoted = false;
      case ',' when !isQuoted:
        endField();
      case '\n' when !isQuoted:
        endRow();
      case '\r' when !isQuoted && i + 1 < text.length && text[i + 1] == '\n':
        break; // The line break itself comes next.
      default:
        field.write(char);
    }
  }
  if (isQuoted) return null;
  endRow();
  return rows;
}
