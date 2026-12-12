import 'package:equatable/equatable.dart';

import '../../../../core/utils/address_normalizer.dart';
import 'label_layout.dart';

/// A Portuguese postal code (CP4-CP3) and the locality after it.
class PostalCodeMatch extends Equatable {
  const PostalCodeMatch(this.code, this.city);
  final String code;

  /// Display form of the text after the code on the same line; null if none.
  final String? city;

  @override
  List<Object?> get props => [code, city];
}

/// The chosen recipient postal code; [line] indexes the input lines.
class PostalCodeResult extends Equatable {
  const PostalCodeResult({this.match, this.line, this.ambiguous = false});
  final PostalCodeMatch? match;
  final int? line;

  /// Several distinct codes and no marker settled which is the recipient's.
  final bool ambiguous;

  @override
  List<Object?> get props => [match, line, ambiguous];
}

class PostalCodeExtractor {
  const PostalCodeExtractor();

  static const _n = AddressNormalizer();

  // 'NNNN-NNN', 'NNNN NNN', en/em dash. 'O' may stand for '0' (see _read).
  static final _candidate = RegExp(
    r'(?<![0-9A-Za-z])([0-9O]{4})(\s?[-–—]\s?|\s)([0-9O]{3})(?![0-9A-Za-z])',
  );

  static final _phoneMarker = RegExp(
    r'\b(?:tel|telef|telefone|tlm|tlf|telem[oó]vel|phone|contacto)\b',
    caseSensitive: false,
  );

  PostalCodeMatch? matchLine(String line) {
    for (final m in _candidate.allMatches(line)) {
      if (_looksLikePhone(line, m)) continue;
      final code = _read(m);
      if (code == null) continue;
      final city = line
          .substring(m.end)
          .replaceAll(RegExp(r'^[\s,;\-–—]+|[\s,;]+$'), '')
          .replaceAll(RegExp(r'\s+'), ' ');
      return PostalCodeMatch(
        code,
        RegExp('[A-Za-zÀ-ÿ]').hasMatch(city) ? city : null,
      );
    }
    return null;
  }

  /// Picks the recipient's code among all lines. See [labelRoles] for
  /// sections; without a recipient marker, sender sections are skipped and,
  /// if several distinct codes remain, the one in the largest block
  /// ([blockAreas], one per line) wins, else the last one — flagged
  /// [PostalCodeResult.ambiguous].
  PostalCodeResult extract(
    List<String> lines, {
    List<double?>? blockAreas,
    List<int>? blocks,
  }) {
    final roles = labelRoles(
      lines,
      endsAddress: (l) => matchLine(l) != null,
      blocks: blocks,
    );
    final found = <(int, PostalCodeMatch)>[
      for (var i = 0; i < lines.length; i++)
        if (matchLine(lines[i]) case final m?) (i, m),
    ];
    final recipient = found.where((f) => roles[f.$1] == LabelRole.recipient);
    final pool =
        recipient.isNotEmpty
            ? recipient.toList()
            : found.where((f) => roles[f.$1] != LabelRole.sender).toList();
    if (pool.isEmpty) return const PostalCodeResult();
    if (pool.map((f) => f.$2.code).toSet().length == 1) {
      return PostalCodeResult(match: pool.first.$2, line: pool.first.$1);
    }
    final pick = _largest(pool, blockAreas) ?? pool.last;
    return PostalCodeResult(match: pick.$2, line: pick.$1, ambiguous: true);
  }

  /// A space-separated 4+3 is only trusted away from phone markers and
  /// other digit groups ('Tel 21 1234 567').
  static bool _looksLikePhone(String line, RegExpMatch m) {
    if (m.group(2)!.trim().isNotEmpty) return false;
    return _phoneMarker.hasMatch(line) ||
        RegExp(r'\d\s*$').hasMatch(line.substring(0, m.start)) ||
        RegExp(r'^\s*\d').hasMatch(line.substring(m.end));
  }

  /// Only 'O'→'0' is repaired, and only when the code is written with a dash
  /// and at least four real digits — otherwise a word could become a code.
  String? _read(RegExpMatch m) {
    final raw = '${m.group(1)}${m.group(3)}';
    if (raw.contains('O')) {
      final digits = raw.replaceAll('O', '').length;
      if (m.group(2)!.trim().isEmpty || digits < 4) return null;
    }
    final fixed = raw.replaceAll('O', '0');
    return _n.postalCode('${fixed.substring(0, 4)}-${fixed.substring(4)}');
  }

  static (int, PostalCodeMatch)? _largest(
    List<(int, PostalCodeMatch)> pool,
    List<double?>? areas,
  ) {
    if (areas == null) return null;
    final sized = [for (final f in pool) (f, areas[f.$1])];
    if (sized.any((s) => s.$2 == null)) return null;
    sized.sort((a, b) => b.$2!.compareTo(a.$2!));
    return sized[0].$2 == sized[1].$2 ? null : sized[0].$1;
  }
}
