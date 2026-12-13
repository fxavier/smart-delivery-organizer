import 'dart:math' as math;

import '../../../../core/utils/address_normalizer.dart';

/// A latitude/longitude pair in degrees.
class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  /// Straight-line distance in metres (equirectangular; exact enough below
  /// a few km, which is the scale of one bairro).
  double metresTo(GeoPoint other) {
    final midLat = (lat + other.lat) / 2 * math.pi / 180;
    final dx = (other.lon - lon) * math.pi / 180 * math.cos(midLat);
    final dy = (other.lat - lat) * math.pi / 180;
    return 6371000 * math.sqrt(dx * dx + dy * dy);
  }
}

/// Offline street positions (Coimbra district, from OpenStreetMap; built by
/// tool/geo/build_coimbra_streets.py). Pure Dart.
///
/// A street is found by its name and the label's locality: the locality is
/// mapped to its municipality, then the street is looked up there. Anything
/// unknown or ambiguous gives null; nothing is guessed.
class StreetPositions {
  const StreetPositions._(this._streets, this._places);

  /// Locates nothing: the app works exactly as without positions.
  static const empty = StreetPositions._({}, {});

  static const _n = AddressNormalizer();

  /// Two names that normalise to the same street ('Rua do Brasil', 'Rua
  /// Brasil') are kept only when they are this close.
  static const _sameStreetMetres = 300.0;

  /// Parses the bundled tab-separated tables (header line first).
  factory StreetPositions.parse({
    required String streetsTsv,
    required String placesTsv,
  }) {
    final places = <String, String?>{};
    for (final cols in _rows(placesTsv)) {
      if (cols.length < 2) continue;
      final place = _n.city(cols[0]);
      final municipality = _n.city(cols[1]);
      // Spellings that only differ in accents/case ('Covêlo', 'Covelo') in
      // two municipalities: the label cannot tell them apart.
      places[place] =
          places.containsKey(place) && places[place] != municipality
              ? null
              : municipality;
    }
    final streets = <String, GeoPoint?>{};
    for (final cols in _rows(streetsTsv)) {
      if (cols.length < 4) continue;
      final lat = double.tryParse(cols[2]);
      final lon = double.tryParse(cols[3]);
      if (lat == null || lon == null) continue;
      final key = _key(_n.city(cols[0]), cols[1]);
      final point = GeoPoint(lat, lon);
      if (!streets.containsKey(key)) {
        streets[key] = point;
      } else if (streets[key] case final GeoPoint known
          when known.metresTo(point) > _sameStreetMetres) {
        streets[key] = null; // ambiguous
      }
    }
    return StreetPositions._(streets, places);
  }

  final Map<String, GeoPoint?> _streets;

  /// Normalised locality → normalised municipality; null when ambiguous.
  final Map<String, String?> _places;

  /// Streets that can be located.
  int get length => _streets.values.nonNulls.length;

  /// Position of [street] in the municipality of [locality], or null.
  GeoPoint? locate(String street, String locality) {
    final municipality = _places[_n.city(locality)];
    if (municipality == null) return null;
    return _streets[_key(municipality, street)];
  }

  static String _key(String municipality, String street) =>
      '$municipality|${_n.street(street)}';

  static Iterable<List<String>> _rows(String tsv) => tsv
      .split('\n')
      .skip(1)
      .where((l) => l.trim().isNotEmpty)
      .map((l) => l.split('\t'));
}
