import 'package:flutter/material.dart';

/// Mengurai format Markdown ringan (`***bold italic***`, `**bold**`, `*italic*`,
/// `` `kode` ``, heading `#`, dan bullet `* ` / `- `) dari jawaban AI menjadi
/// daftar [TextSpan] yang rapi tanpa menampilkan tanda `*` mentah.
List<TextSpan> parseFormattedAiSpans(String rawText, TextStyle baseStyle) {
  final lines = rawText.replaceAll('\r\n', '\n').split('\n');
  final spans = <TextSpan>[];

  for (var i = 0; i < lines.length; i++) {
    if (i > 0) spans.add(const TextSpan(text: '\n'));
    var line = lines[i];

    // Bullet list (* item atau - item) -> • item
    final bulletMatch = RegExp(r'^(\s*)[*-]\s+(.+)$').firstMatch(line);
    var isHeading = false;
    if (bulletMatch != null) {
      final indent = bulletMatch.group(1) ?? '';
      line = '$indent• ${bulletMatch.group(2)!}';
    } else {
      final headingMatch = RegExp(r'^#{1,3}\s+(.+)$').firstMatch(line);
      if (headingMatch != null) {
        isHeading = true;
        line = headingMatch.group(1)!;
      }
    }

    spans.addAll(_parseInlineSpans(
      line,
      isHeading
          ? baseStyle.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: (baseStyle.fontSize ?? 14) + 1.5,
            )
          : baseStyle,
    ));
  }

  return spans;
}

List<TextSpan> _parseInlineSpans(String line, TextStyle baseStyle) {
  final result = <TextSpan>[];
  final buffer = StringBuffer();
  var bold = false;
  var italic = false;
  var code = false;

  void flush() {
    if (buffer.isEmpty) return;
    result.add(TextSpan(
      text: buffer.toString(),
      style: baseStyle.copyWith(
        fontWeight: bold ? FontWeight.w700 : baseStyle.fontWeight,
        fontStyle: italic ? FontStyle.italic : baseStyle.fontStyle,
        fontFamily: code ? 'monospace' : baseStyle.fontFamily,
      ),
    ));
    buffer.clear();
  }

  var i = 0;
  while (i < line.length) {
    if (line.startsWith('***', i)) {
      flush();
      bold = !bold;
      italic = !italic;
      i += 3;
      continue;
    }
    if (line.startsWith('**', i)) {
      flush();
      bold = !bold;
      i += 2;
      continue;
    }
    if (line[i] == '`') {
      flush();
      code = !code;
      i += 1;
      continue;
    }
    if (line[i] == '*') {
      // Perlakukan `*` sebagai tanda miring jika tidak diapit spasi di kedua sisi.
      final prevSpace = i == 0 || line[i - 1] == ' ';
      final nextSpace = i + 1 >= line.length || line[i + 1] == ' ';
      if (!(prevSpace && nextSpace)) {
        flush();
        italic = !italic;
        i += 1;
        continue;
      }
    }
    buffer.write(line[i]);
    i += 1;
  }

  flush();
  return result;
}

/// Widget teks jawaban AI yang memformat Markdown menjadi teks kaya tanpa `*`.
class FormattedAiText extends StatelessWidget {
  const FormattedAiText({super.key, required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: parseFormattedAiSpans(text, style)),
    );
  }
}
