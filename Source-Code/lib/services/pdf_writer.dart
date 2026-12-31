import 'dart:convert';
import 'dart:typed_data';

class PdfDocumentBuilder {
  PdfDocumentBuilder({
    this.pageWidth = 612,
    this.pageHeight = 792,
    this.margin = 48,
  }) : _cursorY = 792 - 48;

  final double pageWidth;
  final double pageHeight;
  final double margin;

  final List<StringBuffer> _pages = [StringBuffer()];
  double _cursorY;

  double get _usableWidth => pageWidth - (margin * 2);

  static String sanitizeAscii(String input) {
    final normalized = input
        .replaceAll('₹', 'Rs. ')
        .replaceAll('→', '->')
        .replaceAll('·', '|')
        .replaceAll('★', '*')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"');
    final buffer = StringBuffer();
    for (final code in normalized.codeUnits) {
      if (code >= 32 && code <= 126) {
        buffer.writeCharCode(code);
      } else if (code == 10 || code == 13 || code == 9) {
        buffer.write(' ');
      }
    }
    return buffer.toString();
  }

  static String escapePdfString(String input) {
    return sanitizeAscii(input)
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }

  void _ensureSpace(double heightNeeded) {
    if (_cursorY - heightNeeded < margin) {
      _pages.add(StringBuffer());
      _cursorY = pageHeight - margin;
    }
  }

  List<String> _wrapText(String text, double fontSize) {
    final cleaned = sanitizeAscii(text).trim();
    if (cleaned.isEmpty) return const [''];
    final approxCharWidth = fontSize * 0.52;
    final maxChars =
        (_usableWidth / approxCharWidth).floor().clamp(24, 140);

    final lines = <String>[];
    final words = cleaned.split(RegExp(r'\s+'));
    var current = StringBuffer();
    for (final word in words) {
      if (current.isEmpty) {
        current.write(word);
      } else if (current.length + 1 + word.length <= maxChars) {
        current.write(' $word');
      } else {
        lines.add(current.toString());
        current = StringBuffer(word);
      }
    }
    if (current.isNotEmpty) {
      lines.add(current.toString());
    }
    return lines;
  }

  void addTitle(String text) {
    addLine(text, fontSize: 18, bold: true, spacingAfter: 4);
  }

  void addSubtitle(String text) {
    addLine(text, fontSize: 10, bold: false, spacingAfter: 10);
  }

  void addSectionHeader(String text) {
    _ensureSpace(26);
    _cursorY -= 6;
    addLine(text, fontSize: 13, bold: true, spacingAfter: 4);
    addDivider();
  }

  void addKeyValue(String key, String value) {
    addLine('$key: $value', fontSize: 10.5, bold: false, spacingAfter: 2);
  }

  void addDivider() {
    _ensureSpace(10);
    final y = _cursorY;
    _pages.last.writeln(
      '0.75 w 0.78 0.78 0.78 RG ${margin.toStringAsFixed(1)} ${y.toStringAsFixed(1)} m ${(pageWidth - margin).toStringAsFixed(1)} ${y.toStringAsFixed(1)} l S 0 0 0 RG',
    );
    _cursorY -= 10;
  }

  void addSpacer([double height = 8]) {
    _cursorY -= height;
    if (_cursorY < margin) {
      _pages.add(StringBuffer());
      _cursorY = pageHeight - margin;
    }
  }

  void addLine(
    String text, {
    double fontSize = 10.5,
    bool bold = false,
    double spacingAfter = 3,
  }) {
    final lineHeight = fontSize * 1.35;
    final wrapped = _wrapText(text, fontSize);
    final fontKey = bold ? 'F2' : 'F1';

    for (final line in wrapped) {
      _ensureSpace(lineHeight + 2);
      final escaped = escapePdfString(line);
      _pages.last.writeln(
        'BT /$fontKey ${fontSize.toStringAsFixed(1)} Tf ${margin.toStringAsFixed(1)} ${_cursorY.toStringAsFixed(1)} Td ($escaped) Tj ET',
      );
      _cursorY -= lineHeight;
    }
    _cursorY -= spacingAfter;
  }

  Uint8List buildBytes() {
    final objects = <String>[];

    // 1: Catalog, 2: Pages, 3: Helvetica, 4: Helvetica-Bold
    // Page objects start at 5: each page uses 2 objects (Page, Content)
    final pageCount = _pages.length;
    final pageObjectIds = <int>[
      for (var i = 0; i < pageCount; i++) 5 + (i * 2),
    ];

    objects.add('<< /Type /Catalog /Pages 2 0 R >>');
    objects.add(
      '<< /Type /Pages /Kids [${pageObjectIds.map((id) => '$id 0 R').join(' ')}] /Count $pageCount >>',
    );
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');

    for (var i = 0; i < pageCount; i++) {
      final pageObjId = 5 + (i * 2);
      final contentObjId = pageObjId + 1;
      final stream = _pages[i].toString();
      final streamBytes = latin1.encode(stream);

      objects.add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${pageWidth.toStringAsFixed(0)} ${pageHeight.toStringAsFixed(0)}] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $contentObjId 0 R >>',
      );
      objects.add(
        '<< /Length ${streamBytes.length} >>\nstream\n$stream\nendstream',
      );
    }

    final output = BytesBuilder();
    void writeAscii(String s) => output.add(latin1.encode(s));

    writeAscii('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(output.length);
      writeAscii('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }

    final xrefOffset = output.length;
    writeAscii('xref\n0 ${objects.length + 1}\n');
    writeAscii('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      final off = offsets[i].toString().padLeft(10, '0');
      writeAscii('$off 00000 n \n');
    }

    writeAscii(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n',
    );
    return output.toBytes();
  }
}
