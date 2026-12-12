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
  static final _cave = RegExp(r'(?:\b(\d)\s+(?:ORD\s+)?)?\bCAVE\b');
  static final _ground = RegExp(r'(?:^|\s)(?:R\s*/\s*C|RC|RES\s+DO\s+CHAO)\b');
  static final _numbered = RegExp(
    r'\b(\d{1,2})\s+(?:ORD\b|ANDAR\b|(?=(?:ESQ|ESQUERDO|ESQUERDA|DTO|DT|DTA|DIR|DIREITO|DIREITA|FRENTE|FRT|FTE|TRAS)\b))',
  );
  static final _negative = RegExp(
    r'\b(?:piso|andar)\s*-\s*(\d)\b',
    caseSensitive: false,
  );
  static final _andarN = RegExp(r'\b(?:ANDAR|PISO)\s+(\d{1,2})\b');
  static final _letterAfterFloor = RegExp(
    r'\b\d{1,2}\s+(?:ORD\s+|ANDAR\s+)([A-Z])\b',
  );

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
    if (n != null) return int.parse(n.group(1)!).toString();
    return null;
  }

  String? _apartment(String t) {
    final side = _side.firstMatch(t);
    if (side != null) return _sides[side.group(1)];
    final id = _doorId.firstMatch(t) ?? _letterAfterFloor.firstMatch(t);
    return id?.group(1);
  }
}
