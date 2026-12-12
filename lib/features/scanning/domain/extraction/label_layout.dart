/// Sender/recipient structure of a label's lines. Pure Dart.
///
/// Heuristic (documented in docs/SCANNING_WORKFLOW.md):
/// - A line starting with a recipient marker ('Destinatário', 'Recipient',
///   'Entregar a', 'Ship to', 'Deliver to', or 'Para:'/'To:' with a colon or
///   alone) opens a recipient section; a sender marker ('Remetente',
///   'Expedidor', 'Sender', 'Shipper', 'Devolver a', 'Return to', or
///   'De:'/'From:') opens a sender section.
/// - A section runs until the next marker or until the line that closes an
///   address (the postal-code line) or the end of its OCR block, whichever
///   comes first; later lines are [LabelRole.unknown].
library;

enum LabelRole { unknown, recipient, sender }

class LabelMarker {
  const LabelMarker(this.role, this.inlineText);
  final LabelRole role;

  /// Text on the marker line after the marker ('Destinatário: Ana' → 'Ana').
  final String inlineText;
}

final _strong = <LabelRole, RegExp>{
  LabelRole.recipient: RegExp(
    r'^\s*(?:destinat[aá]rio|recipient|entregar\s+a|ship\s+to|deliver\s+to)\b[\s:.\-]*(.*)$',
    caseSensitive: false,
  ),
  LabelRole.sender: RegExp(
    r'^\s*(?:remetente|expedidor|sender|shipper|devolver\s+a|return\s+to)\b[\s:.\-]*(.*)$',
    caseSensitive: false,
  ),
};

// Short words only count with a colon or alone on the line.
final _weak = <LabelRole, RegExp>{
  LabelRole.recipient: RegExp(
    r'^\s*(?:para|to)\s*(?::\s*(.*))?$',
    caseSensitive: false,
  ),
  LabelRole.sender: RegExp(
    r'^\s*(?:de|from)\s*(?::\s*(.*))?$',
    caseSensitive: false,
  ),
};

LabelMarker? labelMarker(String line) {
  for (final patterns in [_strong, _weak]) {
    for (final e in patterns.entries) {
      final m = e.value.firstMatch(line);
      if (m != null) return LabelMarker(e.key, (m.group(1) ?? '').trim());
    }
  }
  return null;
}

/// Role of each line; [endsAddress] marks the line that closes an address.
/// With [blocks] (OCR block index per line) a section also ends at a block
/// boundary, unless the block ended with a bare marker line ('Destinatário:'),
/// which then applies to the next block.
List<LabelRole> labelRoles(
  List<String> lines, {
  required bool Function(String line) endsAddress,
  List<int>? blocks,
}) {
  var current = LabelRole.unknown;
  var carry = false;
  final roles = <LabelRole>[];
  for (var i = 0; i < lines.length; i++) {
    final newBlock = blocks != null && i > 0 && blocks[i] != blocks[i - 1];
    if (newBlock && !carry) current = LabelRole.unknown;
    final marker = labelMarker(lines[i]);
    current = marker?.role ?? current;
    roles.add(current);
    carry = marker != null && marker.inlineText.isEmpty;
    if (endsAddress(lines[i])) current = LabelRole.unknown;
  }
  return roles;
}
