import 'package:equatable/equatable.dart';

import 'address_extractor.dart';
import 'label_layout.dart';
import 'postal_code_extractor.dart';

/// The recipient's name; [line] indexes the input lines.
class RecipientResult extends Equatable {
  const RecipientResult({this.name, this.line, this.ambiguous = false});
  final String? name;
  final int? line;

  /// The marker and the street line point at different name candidates.
  final bool ambiguous;

  @override
  List<Object?> get props => [name, line, ambiguous];
}

/// Finds the recipient's name line. Candidates, in priority order:
/// 1. the text after a recipient marker on its own line, or one of the two
///    lines that follow the marker;
/// 2. the nearest acceptable line (at most two lines) above the street line.
/// Different candidates → the first one, flagged ambiguous.
class RecipientExtractor {
  const RecipientExtractor();

  static const _address = AddressExtractor();
  static const _postal = PostalCodeExtractor();

  static final _carrierWords = RegExp(
    r'\b(?:dpd|pickup|predict|classic|kg|tel|telef|tlm|telem[oó]vel|nif|nipc|'
    r'ref|ctt|gls|ups|seur|nacex|email|e-mail|portugal)\b',
    caseSensitive: false,
  );

  RecipientResult extract(
    List<String> lines, {
    int? streetLine,
    int? postalLine,
  }) {
    final anchor = streetLine ?? postalLine ?? lines.length;
    final candidates =
        [
          _afterMarker(lines, anchor),
          if (streetLine != null) _aboveStreet(lines, streetLine),
        ].whereType<(int, String)>().toList();
    if (candidates.isEmpty) return const RecipientResult();
    final first = candidates.first;
    final distinct = candidates.map((c) => c.$2.toLowerCase()).toSet();
    return RecipientResult(
      name: first.$2,
      line: first.$1,
      ambiguous: distinct.length > 1,
    );
  }

  /// Whether [line] can be a person or company name.
  bool isNameLine(String line) {
    final t = line.trim();
    if (t.isEmpty || RegExp(r'[0-9:@]').hasMatch(t)) return false;
    if (_carrierWords.hasMatch(t)) return false;
    if (labelMarker(t) != null ||
        _address.isStreetLine(t) ||
        _address.isNeighbourhoodLine(t)) {
      return false;
    }
    final words = t.split(RegExp(r'\s+'));
    if (words.length < 2) return false;
    final isCode = t == t.toUpperCase() && words.every((w) => w.length <= 3);
    return !isCode;
  }

  (int, String)? _afterMarker(List<String> lines, int anchor) {
    for (
      var m = (anchor < lines.length ? anchor : lines.length - 1);
      m >= 0;
      m--
    ) {
      final marker = labelMarker(lines[m]);
      if (marker == null) {
        if (m < anchor && _postal.matchLine(lines[m]) != null) return null;
        continue;
      }
      if (marker.role != LabelRole.recipient) return null;
      if (isNameLine(marker.inlineText)) return (m, marker.inlineText.trim());
      for (var i = m + 1; i < anchor && i <= m + 2; i++) {
        if (isNameLine(lines[i])) return (i, lines[i].trim());
      }
      return null;
    }
    return null;
  }

  (int, String)? _aboveStreet(List<String> lines, int streetLine) {
    for (var i = streetLine - 1; i >= 0 && i >= streetLine - 2; i--) {
      if (isNameLine(lines[i])) return (i, lines[i].trim());
      if (labelMarker(lines[i]) != null) return null;
      if (_postal.matchLine(lines[i]) != null) return null;
    }
    return null;
  }
}
