/// Sender/recipient structure of a label's lines. Pure Dart.
///
/// Heuristic (documented in docs/SCANNING_WORKFLOW.md):
/// - A line starting with a recipient marker ('Destinatário', 'Recipient',
///   'Entregar a', 'Ship to', 'Deliver to', or 'Para:'/'To:' with a colon or
///   alone) opens a recipient section; a sender marker ('Remetente',
///   'Expedidor', 'Sender', 'Shipper', 'Devolver a', 'Return to', or
///   'De:'/'From:') opens a sender section.
/// - A section runs until the next marker or until the line that closes an
///   address (its postal-code line), across OCR blocks; see [labelRoles] for
///   the exceptions. Unmarked lines are [LabelRole.unknown].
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

// Covers every AddressNormalizer street type (tested), plus accented forms.
const _typeWords = [
  'rua',
  'avenida',
  'travessa',
  'largo',
  'praça',
  'praca',
  'estrada',
  'alameda',
  'beco',
  'calçada',
  'calcada',
  'urbanização',
  'urbanizacao',
  'quinta',
  'rotunda',
];
const _typeAbbreviations = [
  'r',
  'av',
  'ave',
  'avn',
  'avda',
  'tv',
  'trv',
  'trav',
  'lg',
  'lgo',
  'pc',
  'pç',
  'pca',
  'pr',
  'est',
  'estr',
  'al',
  'alam',
  'bc',
  'bco',
  'calc',
  'cc',
  'urb',
  'qta',
  'rot',
];
final _streetType = RegExp(
  '^(?:${_typeWords.join('|')}|(?:${_typeAbbreviations.join('|')})\\.?)'
  r'(?=\s|$)',
  caseSensitive: false,
);

/// End offset of the street type that starts [line] ('Rua', 'Av.'), or null.
int? streetTypeAt(String line) => _streetType.firstMatch(line)?.end;

/// Role of each line; [endsAddress] marks the line that closes an address
/// (the postal-code line).
///
/// A marked section (recipient or sender) starts at its marker line and runs
/// across OCR blocks until its own postal line or the next marker, except:
/// - a marker line that already carries a name ('Remetente: Loja Lda') must
///   be followed by an address line (street or postal); otherwise the
///   section is that line alone;
/// - a section that reaches neither a postal line of its own nor another
///   marker ends at the end of the marker's OCR block ([blocks], one index
///   per line), or right after the marker line when there are no blocks.
List<LabelRole> labelRoles(
  List<String> lines, {
  required bool Function(String line) endsAddress,
  List<int>? blocks,
}) {
  final roles = List.filled(lines.length, LabelRole.unknown);
  bool isAddress(int i) =>
      streetTypeAt(lines[i].trim()) != null || endsAddress(lines[i]);
  for (var i = 0; i < lines.length; i++) {
    final marker = labelMarker(lines[i]);
    if (marker == null) continue;
    var end = i;
    var bounded = false;
    for (var j = i + 1; j < lines.length; j++) {
      if (labelMarker(lines[j]) != null) {
        bounded = true;
        break;
      }
      end = j;
      if (endsAddress(lines[j])) {
        bounded = true;
        break;
      }
    }
    final named = marker.inlineText.isNotEmpty;
    if (named && (i + 1 >= lines.length || !isAddress(i + 1))) {
      end = i;
    } else if (!bounded) {
      end = i;
      while (blocks != null &&
          end + 1 < lines.length &&
          blocks[end + 1] == blocks[i]) {
        end++;
      }
    }
    for (var k = i; k <= end; k++) {
      roles[k] = marker.role;
    }
    i = end;
  }
  return roles;
}
