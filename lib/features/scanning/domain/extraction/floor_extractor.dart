import 'package:equatable/equatable.dart';

import '../../../../core/utils/address_normalizer.dart';

/// Floor and apartment read from a fragment of label text.
///
/// [floor] uses the canonical form of `floor.dart` ('RC', 'CAVE', 'CAVE2',
/// 'LOJA', 'SOBRELOJA', '1', '2' …); [apartment] is 'ESQ', 'DTO', 'FRENTE',
/// 'TRAS' or a literal door id uppercased ('B', '3B'). Null = not found.
class FloorInfo extends Equatable {
  const FloorInfo({this.floor, this.apartment});
  final String? floor;
  final String? apartment;

  bool get isEmpty => floor == null && apartment == null;

  @override
  List<Object?> get props => [floor, apartment];
}

/// Reads floor/apartment from free text such as '3º Esq', 'R/C Dto',
/// '2.ª Cave', 'Fração B'. Pure Dart, deterministic.
class FloorExtractor {
  const FloorExtractor();

  static const _n = AddressNormalizer();

  static const _sides = {
    'ESQ': 'ESQ',
    'ESQUERDO': 'ESQ',
    'ESQUERDA': 'ESQ',
    'DTO': 'DTO',
    'DT': 'DTO',
    'DTA': 'DTO',
    'DIR': 'DTO',
    'DIREITO': 'DTO',
    'DIREITA': 'DTO',
    'FRENTE': 'FRENTE',
    'FRT': 'FRENTE',
    'FTE': 'FRENTE',
    'TRAS': 'TRAS',
  };

  static final _side = RegExp('\\b(${_sides.keys.join('|')})\\b');
  static final _doorId = RegExp(
    r'\b(?:FRACAO|FRAC|APARTAMENTO|APTO|APT|AP)\s+([A-Z0-9]{1,4})\b',
  );
  static final _cave = RegExp(r'(?:\b(\d{1,2})\s+(?:ORD\s+)?)?\bCAVE\b');
  static final _ground = RegExp(r'(?:^|\s)(?:R\s*/\s*C|RC|RES\s+DO\s+CHAO)\b');
  static final _numbered = RegExp(
    '\\b(\\d{1,2})\\s+(?:ORD\\b|ANDAR\\b|(?=(?:${_sides.keys.join('|')})\\b))',
  );
  static final _negative = RegExp(
    r'\b(?:piso|andar)\s*-\s*(\d{1,2})\b',
    caseSensitive: false,
  );
  static final _andarN = RegExp(r'\b(?:ANDAR|PISO)\s+(\d{1,2})\b');
  static final _letterAfterFloor = RegExp(
    r'\b\d{1,2}\s+(?:ORD\s+|ANDAR\s+)([A-Z])\b',
  );

  /// Used by the confirmation form (integration) to canonicalise the floor
  /// the courier types or edits.
  ///
  /// Canonical floor/apartment for one courier-typed value ('R/C', '1º',
  /// 'Cave', '2 Esq'). Unlike [extract], a bare number is a floor ('3' → '3',
  /// '0' → 'RC', '-1' → 'CAVE'); unrecognised text is kept uppercased, as
  /// floor.dart prescribes; blank → unknown.
  FloorInfo canonicalise(String input) {
    final t = input.trim();
    if (t.isEmpty) return const FloorInfo();
    final bare = RegExp(r'^(-?)\s*(\d{1,2})$').firstMatch(t);
    if (bare != null) {
      final n = int.parse(bare[2]!);
      if (bare[1]!.isNotEmpty && n > 0) {
        return FloorInfo(floor: n == 1 ? 'CAVE' : 'CAVE$n');
      }
      return FloorInfo(floor: n == 0 ? 'RC' : '$n');
    }
    final info = extract(t);
    if (info.floor != null || isSideWord(t)) return info;
    // No floor recognised: keep the courier's text (normalised, as floor.dart
    // prescribes) so nothing typed is lost, alongside any apartment found.
    return FloorInfo(floor: _n.text(t), apartment: info.apartment);
  }

  /// Whether [word] is an apartment side ('Esq', 'Dto.', 'Frente', 'Trás').
  bool isSideWord(String word) => _sides.containsKey(_n.text(word));

  FloorInfo extract(String text) {
    final t = _prepare(text);
    return FloorInfo(floor: _floor(t), apartment: _apartment(t));
  }

  /// Uppercase, no diacritics; ordinal marks ('º', 'ª', '.º') become the
  /// token 'ORD' so '3º' and '3' stay distinguishable.
  /// Negative floors ('Piso -1') become cave levels ('1 CAVE') first, since
  /// normalisation drops the minus sign.
  String _prepare(String text) => _n.text(
    text
        .replaceAllMapped(_negative, (m) => ' ${m[1]} CAVE ')
        .replaceAll(RegExp(r'\.?\s*[º°ª]'), ' ORD '),
  );

  String? _floor(String t) {
    final cave = _cave.firstMatch(t);
    if (cave != null) {
      final level = int.tryParse(cave.group(1) ?? '') ?? 1;
      return level <= 1 ? 'CAVE' : 'CAVE$level';
    }
    if (_ground.hasMatch(t)) return 'RC';
    if (RegExp(r'\bSOBRELOJA\b').hasMatch(t)) return 'SOBRELOJA';
    if (RegExp(r'\bLOJA\b').hasMatch(t)) return 'LOJA';
    final n = _numbered.firstMatch(t) ?? _andarN.firstMatch(t);
    if (n != null) {
      final level = int.parse(n.group(1)!);
      return level == 0 ? 'RC' : '$level';
    }
    return null;
  }

  String? _apartment(String t) {
    final side = _side.firstMatch(t);
    if (side != null) return _sides[side.group(1)];
    final id = _doorId.firstMatch(t) ?? _letterAfterFloor.firstMatch(t);
    return id?.group(1);
  }
}
