/// Deterministic normalisation of Portuguese address parts. Pure Dart.
///
/// Used to compare addresses, never to rewrite what the courier sees.
class AddressNormalizer {
  const AddressNormalizer();

  static const _diacritics = {
    'Á': 'A',
    'À': 'A',
    'Â': 'A',
    'Ã': 'A',
    'Ä': 'A',
    'É': 'E',
    'È': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'Í': 'I',
    'Ì': 'I',
    'Î': 'I',
    'Ï': 'I',
    'Ó': 'O',
    'Ò': 'O',
    'Ô': 'O',
    'Õ': 'O',
    'Ö': 'O',
    'Ú': 'U',
    'Ù': 'U',
    'Û': 'U',
    'Ü': 'U',
    'Ç': 'C',
    'Ñ': 'N',
    'º': '',
    'ª': '',
    '°': '',
  };

  /// First-token street type abbreviations → canonical word.
  static const _streetTypes = {
    'R': 'RUA',
    'AV': 'AVENIDA',
    'AVE': 'AVENIDA',
    'AVN': 'AVENIDA',
    'AVDA': 'AVENIDA',
    'TV': 'TRAVESSA',
    'TRV': 'TRAVESSA',
    'TRAV': 'TRAVESSA',
    'LG': 'LARGO',
    'LGO': 'LARGO',
    'PC': 'PRACA',
    'PCA': 'PRACA',
    'PR': 'PRACA',
    'EST': 'ESTRADA',
    'ESTR': 'ESTRADA',
    'AL': 'ALAMEDA',
    'ALAM': 'ALAMEDA',
    'BC': 'BECO',
    'BCO': 'BECO',
    'CALC': 'CALCADA',
    'CC': 'CALCADA',
    'URB': 'URBANIZACAO',
    'QTA': 'QUINTA',
    'ROT': 'ROTUNDA',
  };

  // ponytail: dropping particles assumes "Rua da X" and "Rua X" never coexist
  // in one postal code; revisit if a real conflict shows up.
  static const _particles = {'D', 'DA', 'DE', 'DO', 'DAS', 'DOS'};
  static const _numberMarkers = {'N', 'NO', 'NR', 'NUM', 'NUMERO'};

  /// Uppercase, no diacritics, punctuation → space, single spaces.
  /// Keeps letters, digits and '/'.
  String text(String input) {
    final upper = input.toUpperCase();
    final buf = StringBuffer();
    for (final ch in upper.split('')) {
      buf.write(_diacritics[ch] ?? ch);
    }
    return buf.toString().replaceAll(RegExp(r'[^A-Z0-9/]+'), ' ').trim();
  }

  String street(String input) {
    final tokens = text(input).split(' ').where((t) => t.isNotEmpty).toList();
    // Strip trailing door number ("…, n.º 100", "… 100A").
    while (tokens.length > 2 &&
        (RegExp(r'^\d+[A-Z]?$').hasMatch(tokens.last) ||
            _numberMarkers.contains(tokens.last))) {
      tokens.removeLast();
    }
    if (tokens.length > 1 && _numberMarkers.contains(tokens.last)) {
      tokens.removeLast();
    }
    if (tokens.isNotEmpty) {
      tokens[0] = _streetTypes[tokens[0]] ?? tokens[0];
    }
    return tokens.where((t) => !_particles.contains(t)).join(' ');
  }

  /// '100 A' → '100A'; '12-14' kept; null when there is no digit (e.g. 's/n').
  String? buildingNumber(String input) {
    var t = text(input.replaceAll('-', ' - '));
    t = t.replaceFirst(RegExp(r'^(N|NO|NR|NUM|NUMERO)\s+'), '');
    if (!RegExp(r'\d').hasMatch(t)) return null;
    final raw = input.toUpperCase();
    // Keep a dash only between two numbers (ranges such as 12-14).
    final range = RegExp(r'(\d+)\s*-\s*(\d+)').firstMatch(raw);
    if (range != null) return '${range.group(1)}-${range.group(2)}';
    return t.replaceAll(' ', '');
  }

  /// Portuguese CP4-CP3 ('3000-123'); null when invalid.
  String? postalCode(String input) {
    final m = RegExp(
      r'^\s*([1-9]\d{3})\s*[-–—]?\s*(\d{3})\s*$',
    ).firstMatch(input);
    return m == null ? null : '${m.group(1)}-${m.group(2)}';
  }

  String city(String input) => text(input);

  /// Entrance/door label ('Entrada A' stays 'ENTRADA A'); null when blank.
  String? entrance(String? input) {
    if (input == null) return null;
    final t = text(input);
    return t.isEmpty ? null : t;
  }
}
