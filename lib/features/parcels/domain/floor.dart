/// Canonical floor representation stored in `Parcel.floor`.
///
/// Canonical values (uppercase, no diacritics):
///   'CAVE'       — cave / basement (sub-levels: 'CAVE2', 'CAVE3' …)
///   'RC'         — rés-do-chão (R/C)
///   'LOJA'       — shop level
///   'SOBRELOJA'  — mezzanine
///   '1', '2', …  — numbered floors (1.º andar → '1')
///   anything else — unrecognised text kept as-is (uppercased) so nothing is lost
///   null         — unknown floor
///
/// Apartment identifiers (`Parcel.apartment`) are free text such as
/// 'ESQ', 'DTO', 'FRENTE', 'TRAS', 'A', '3B'. Display preserves them.
library;

const _named = <String, int>{'CAVE': -10, 'RC': 0, 'LOJA': 1, 'SOBRELOJA': 2};

/// Sort rank: lower first. Unknown/unrecognised floors sort last.
int floorRank(String? floor) {
  if (floor == null) return 1 << 30;
  final cave = RegExp(r'^CAVE(\d+)$').firstMatch(floor);
  if (cave != null) return -10 - int.parse(cave.group(1)!);
  final named = _named[floor];
  if (named != null) return named;
  final n = int.tryParse(floor);
  if (n != null) return n * 10;
  return (1 << 30) - 1;
}

/// pt-PT label for a canonical floor; null → 'Piso desconhecido'.
String floorLabel(String? floor) {
  if (floor == null) return 'Piso desconhecido';
  final cave = RegExp(r'^CAVE(\d+)$').firstMatch(floor);
  if (cave != null) return '${cave.group(1)}.ª Cave';
  switch (floor) {
    case 'CAVE':
      return 'Cave';
    case 'RC':
      return 'R/C';
    case 'LOJA':
      return 'Loja';
    case 'SOBRELOJA':
      return 'Sobreloja';
  }
  final n = int.tryParse(floor);
  if (n != null) return '$n.º Andar';
  return floor;
}
