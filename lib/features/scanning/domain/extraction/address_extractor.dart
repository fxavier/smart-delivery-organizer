import 'package:equatable/equatable.dart';

import '../../../../core/utils/address_normalizer.dart';

/// One street line split into its parts. [street] keeps the display form
/// (original casing, trimmed). [remainder] is the text after the door number
/// (minus the entrance), where floor information usually sits.
class StreetAddress extends Equatable {
  const StreetAddress({
    required this.street,
    this.buildingNumber,
    this.entrance,
    this.remainder = '',
  });
  final String street;
  final String? buildingNumber;
  final String? entrance;
  final String remainder;

  @override
  List<Object?> get props => [street, buildingNumber, entrance, remainder];
}

/// Reads Portuguese street lines ('Rua da Sofia, n.º 100', 'Av. Y, 12-14').
class AddressExtractor {
  const AddressExtractor();

  static const _n = AddressNormalizer();

  static final _streetType = RegExp(
    r'^(?:rua|r\.|r|avenida|avda\.?|av\.?|travessa|trav\.?|tv\.?|largo|lgo\.?|'
    r'lg\.?|praça|praca|pç\.?|pc\.?|estrada|estr\.?|est\.|alameda|al\.?|beco|'
    r'bc\.?|calçada|calcada|urbanização|urbanizacao|urb\.?)(?=\s|$)',
    caseSensitive: false,
  );

  // Optional 'n.º' marker, then a number, range or number+letter.
  static final _door = RegExp(
    r'(?<=^|[\s,])(?:n\.?\s*[º°o]\.?\s*|nr\.?\s*|n\.\s*|lote\s+|lt\.\s*)?'
    r'(\d{1,5}(?:\s*-\s*\d{1,5})?[A-Za-z]?)(?=$|[\s,;])',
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
    return StreetAddress(
      street: street,
      buildingNumber: number,
      entrance: entrance(rest),
      remainder: _clean(remainder),
    );
  }

  static String _clean(String s) => s
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^[\s,;\-–]+|[\s,;\-–]+$'), '');
}
