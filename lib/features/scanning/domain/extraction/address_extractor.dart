import 'package:equatable/equatable.dart';

import '../../../../core/utils/address_normalizer.dart';
import 'floor_extractor.dart';
import 'label_layout.dart';
import 'postal_code_extractor.dart';

/// One street line split into its parts. [street] keeps the display form
/// (original casing, trimmed). [remainder] is the text after the door number
/// (minus the entrance), where floor information usually sits.
class StreetAddress extends Equatable {
  const StreetAddress({
    required this.street,
    this.buildingNumber,
    this.entrance,
    this.remainder = '',
    this.ambiguousNumber = false,
  });
  final String street;
  final String? buildingNumber;
  final String? entrance;
  final String remainder;

  /// The door number might be a floor ('Rua X 2 Dto') or text after it is
  /// left unexplained ('Rua X 10 3 A'): door number and floor need review.
  final bool ambiguousNumber;

  @override
  List<Object?> get props => [
    street,
    buildingNumber,
    entrance,
    remainder,
    ambiguousNumber,
  ];
}

/// The street line chosen on a label; [line] indexes the input lines.
class StreetPick extends Equatable {
  const StreetPick(this.address, this.line, {this.ambiguous = false});
  final StreetAddress address;
  final int line;

  /// Several different street lines could be the recipient's.
  final bool ambiguous;

  @override
  List<Object?> get props => [address, line, ambiguous];
}

/// Reads Portuguese street lines ('Rua da Sofia, n.º 100', 'Av. Y, 12-14').
class AddressExtractor {
  const AddressExtractor();

  static const _n = AddressNormalizer();
  static const _floors = FloorExtractor();

  // Covers every AddressNormalizer street type (tested), plus accented forms.
  static const _typeWords = [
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
  static const _typeAbbreviations = [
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
  static final _streetType = RegExp(
    '^(?:${_typeWords.join('|')}|(?:${_typeAbbreviations.join('|')})\\.?)'
    r'(?=\s|$)',
    caseSensitive: false,
  );

  // Optional 'n.º' marker, then a number, range or number+letter.
  static final _door = RegExp(
    r'(?<=^|[\s,])(?:n\.?\s*[º°o]\.?\s*|nr\.?\s*|n\.\s*|lote\s+|lt\.\s*)?'
    r'(\d{1,5}(?:\s*-\s*\d{1,5})?(?:[A-Za-z]|\s[A-Za-z](?=$|[\s,;]))?)'
    r'(?=$|[\s,;])',
    caseSensitive: false,
  );
  static final _noNumber = RegExp(
    r'(?<=^|[\s,])s\s*/\s*n\b',
    caseSensitive: false,
  );

  // A number followed by a particle is part of the name ('Rua 1 de Maio').
  static final _particleAfter = RegExp(
    r'^\s+(?:de|do|da|dos|das)\b',
    caseSensitive: false,
  );

  static final _entrance = RegExp(
    r'\b(?:(entrada|bloco)\s*|(ent|bl)(?:\.\s*|\s+))([a-z0-9]{1,3})\b',
    caseSensitive: false,
  );

  bool isStreetLine(String line) => _streetType.hasMatch(line.trim());

  static const _postal = PostalCodeExtractor();

  /// How far above the postal line the street may sit (name, street, extra
  /// line such as 'Entrada B', then the postal line).
  static const _maxStreetDistance = 4;

  /// With [postalLine]: the nearest street line above it, never crossing a
  /// marker or another address's postal line. Without: the last street line
  /// of the recipient section (or outside sender sections), flagged
  /// [StreetPick.ambiguous] when several different streets qualify.
  StreetPick? find(List<String> lines, {int? postalLine, List<int>? blocks}) {
    if (postalLine != null) return _above(lines, postalLine);
    bool ends(String l) => _postal.matchLine(l) != null;
    final roles = labelRoles(lines, endsAddress: ends, blocks: blocks);
    final found = <StreetPick>[
      for (var i = 0; i < lines.length; i++)
        if (parse(lines[i]) case final s?) StreetPick(s, i),
    ];
    final recipient = found.where((f) => roles[f.line] == LabelRole.recipient);
    final pool =
        recipient.isNotEmpty
            ? recipient.toList()
            : found.where((f) => roles[f.line] != LabelRole.sender).toList();
    if (pool.isEmpty) return null;
    final distinct = pool.map((f) => _n.street(f.address.street)).toSet();
    return StreetPick(
      pool.last.address,
      pool.last.line,
      ambiguous: distinct.length > 1,
    );
  }

  StreetPick? _above(List<String> lines, int postalLine) {
    final stop = postalLine - _maxStreetDistance;
    for (var i = postalLine - 1; i >= 0 && i >= stop; i--) {
      final s = parse(lines[i]);
      if (s != null) return StreetPick(s, i);
      if (labelMarker(lines[i]) != null ||
          _postal.matchLine(lines[i]) != null) {
        return null;
      }
    }
    return null;
  }

  /// Null when [line] does not start with a street type.
  StreetAddress? parse(String line) {
    final text = line.trim();
    if (!isStreetLine(text)) return null;
    final door = _doorMatch(text);
    if (door == null) {
      final sn = _noNumber.firstMatch(text);
      if (sn == null) return StreetAddress(street: _clean(text));
      return _withRest(
        _clean(text.substring(0, sn.start)),
        null,
        text.substring(sn.end),
      );
    }
    return _withRest(
      _clean(text.substring(0, door.start)),
      _n.buildingNumber(door.group(1)!),
      text.substring(door.end),
    );
  }

  /// Entrance label in canonical display form ('Entrada A', 'Bloco B').
  String? entrance(String text) {
    final m = _entrance.firstMatch(text);
    if (m == null) return null;
    final kind = (m.group(1) ?? m.group(2)!).toLowerCase();
    final label = kind.startsWith('b') ? 'Bloco' : 'Entrada';
    return '$label ${m.group(3)!.toUpperCase()}';
  }

  RegExpMatch? _doorMatch(String text) {
    final typeEnd = _streetType.firstMatch(text)!.end;
    for (final m in _door.allMatches(text)) {
      if (m.start < typeEnd) continue;
      if (_particleAfter.hasMatch(text.substring(m.end))) continue;
      return m;
    }
    return null;
  }

  StreetAddress _withRest(String street, String? number, String rest) {
    final ent = _entrance.firstMatch(rest);
    final remainder =
        ent == null ? rest : rest.replaceRange(ent.start, ent.end, ' ');
    final cleaned = _clean(remainder);
    return StreetAddress(
      street: street,
      buildingNumber: number,
      entrance: entrance(rest),
      remainder: cleaned,
      ambiguousNumber: number != null && _ambiguous(cleaned),
    );
  }

  /// The door number may really be a floor ('2 Dto'), or the text after it
  /// holds numbers/letters that no floor rule explains ('10 3 A').
  bool _ambiguous(String remainder) {
    final tokens =
        remainder.split(RegExp(r'[\s,;]+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return false;
    if (_floors.isSideWord(tokens.first)) return true;
    if (_floors.extract(remainder).floor != null) return false;
    return tokens.any((t) => RegExp(r'^(?:\d+|[A-Za-z])$').hasMatch(t));
  }

  static String _clean(String s) => s
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s,;\-–]+|[\s,;\-–]+$'), '');
}
