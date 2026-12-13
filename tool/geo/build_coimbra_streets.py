"""Builds the offline street-position tables for Coimbra district from OSM.

Outputs (tab-separated, UTF-8, sorted, one header line):
  assets/geo/coimbra_streets.tsv  municipality, street, lat, lon
  assets/geo/coimbra_places.tsv   place, municipality

Only streets whose name is unique in their municipality are written: a name
whose ways lie more than ~300 m apart (two 'Rua da Escola' in two villages)
is ambiguous and left out, so the app never guesses. Places map a postal
locality ('Souselas') to its municipality; a place name found in two
municipalities is left out.

Data © OpenStreetMap contributors, ODbL 1.0.

Needs pyosmium and shapely (pip install osmium shapely). Run from the repo
root:
    python3 tool/geo/build_coimbra_streets.py path/to/portugal-latest.osm.pbf
    python3 tool/geo/build_coimbra_streets.py --self-test
"""
import csv
import math
import re
import sys
import unicodedata
from collections import defaultdict
from pathlib import Path

DISTRICT = 'Coimbra'
OUT = Path('assets/geo')
CLUSTER_M = 300  # ways of one name closer than this are one street

# Highway types that carry delivery addresses.
SKIP = re.compile(
    r'^(motorway|motorway_link|trunk_link|footway|path|cycleway|steps|track|'
    r'bridleway|construction|proposed|corridor|platform|bus_stop|elevator|'
    r'raceway|via_ferrata|services|rest_area)$'
)
PLACES = {'city', 'town', 'village', 'hamlet', 'suburb', 'quarter',
          'neighbourhood', 'locality', 'isolated_dwelling'}


def norm(s: str) -> str:
    """Uppercase, no diacritics, punctuation → space, particles dropped.
    Only used to detect duplicates here; the app normalises names itself."""
    s = unicodedata.normalize('NFKD', s.upper())
    s = ''.join(c for c in s if not unicodedata.combining(c))
    words = re.sub(r'[^A-Z0-9]+', ' ', s).split()
    return ' '.join(w for w in words if w not in {'D', 'DA', 'DE', 'DO', 'DAS', 'DOS'})


def metres(a, b) -> float:
    """Equirectangular distance between (lat, lon) points; exact enough
    below a few km."""
    lat = math.radians((a[0] + b[0]) / 2)
    dx = math.radians(b[1] - a[1]) * math.cos(lat)
    dy = math.radians(b[0] - a[0])
    return 6371000 * math.hypot(dx, dy)


def clusters(points, eps=CLUSTER_M):
    """Single-linkage groups of (lat, lon) points closer than eps metres."""
    groups = []
    for p in points:
        hit = [g for g in groups if any(metres(p, q) < eps for q in g)]
        groups = [g for g in groups if g not in hit] + [[p] + [q for g in hit for q in g]]
    return groups


def unambiguous(streets):
    """{(municipality, name): [(lat, lon)]} → {(municipality, name): (lat, lon)}
    for names forming one cluster (after normalisation) in their
    municipality; the position is the mean of the way midpoints."""
    by_key = defaultdict(list)
    names = defaultdict(set)
    for (m, name), pts in streets.items():
        by_key[(m, norm(name))].extend(pts)
        names[(m, norm(name))].add(name)
    out = {}
    for key, pts in by_key.items():
        if len(clusters(pts)) != 1:
            continue
        name = sorted(names[key])[0]  # deterministic display name
        out[(key[0], name)] = (
            round(sum(p[0] for p in pts) / len(pts), 5),
            round(sum(p[1] for p in pts) / len(pts), 5),
        )
    return out


def parish_names(name):
    """'União das Freguesias de Souselas e Botão' and 'Souselas e Botão' →
    ['Souselas', 'Botão'] (merged parishes keep their old names)."""
    m = re.match(r'^União das Freguesias d[eoa]s?\s+(.*)$', name)
    parts = re.split(r'\s*[,()]\s*|\s+e\s+', m.group(1) if m else name)
    return [p.strip() for p in parts if p.strip()]


# Postal localities are parishes, cities, towns or villages; a hamlet of the
# same name elsewhere must not make the name ambiguous.
RANK = {'parish': 3, 'city': 3, 'town': 3, 'village': 2, 'suburb': 2,
        'quarter': 1, 'neighbourhood': 1, 'hamlet': 0, 'locality': 0,
        'isolated_dwelling': 0}


def place_table(places, municipalities):
    """[(place, municipality, kind)] → {place: municipality}. Only the
    highest-ranked kind of each name counts; a name still found in two
    municipalities is left out. Every municipality maps to itself."""
    best = {}
    for p, m, kind in places:
        r = RANK[kind]
        if p not in best or r > best[p][0]:
            best[p] = (r, {m})
        elif r == best[p][0]:
            best[p][1].add(m)
    out = {p: next(iter(ms)) for p, (_, ms) in best.items() if len(ms) == 1}
    out.update({m: m for m in municipalities})
    return out


def self_test():
    assert norm('Rua da Sofia') == norm('RUA SOFIA') == 'RUA SOFIA'
    assert norm('Praça 8 de Maio') == 'PRACA 8 MAIO'
    assert 110 < metres((40.2, -8.4), (40.201, -8.4)) < 112
    assert len(clusters([(40.2, -8.4), (40.2005, -8.4)])) == 1
    assert len(clusters([(40.2, -8.4), (40.3, -8.4)])) == 2
    # chained: a-b and b-c close, a-c far → one street
    assert len(clusters([(40.2, -8.4), (40.3, -8.4), (40.2025, -8.4)], eps=300)) == 2
    assert len(clusters([(40.2, -8.4), (40.2025, -8.4), (40.205, -8.4)], eps=300)) == 1
    t = unambiguous({
        ('Coimbra', 'Rua da Sofia'): [(40.21, -8.43), (40.2102, -8.4302)],
        ('Coimbra', 'Rua da Escola'): [(40.21, -8.43)],
        ('Coimbra', 'Rua Escola'): [(40.31, -8.43)],  # same name after norm
        ('Lousã', 'Rua da Escola'): [(40.11, -8.25)],
    })
    assert t == {
        ('Coimbra', 'Rua da Sofia'): (40.2101, -8.4301),
        ('Lousã', 'Rua da Escola'): (40.11, -8.25),
    }, t
    p = place_table([('Souselas', 'Coimbra', 'town'),
                     ('Souselas', 'Tábua', 'hamlet'),
                     ('Ribeira', 'Coimbra', 'village'),
                     ('Ribeira', 'Lousã', 'village')], ['Coimbra', 'Lousã'])
    assert p == {'Souselas': 'Coimbra', 'Coimbra': 'Coimbra', 'Lousã': 'Lousã'}
    assert parish_names('Souselas e Botão') == ['Souselas', 'Botão']
    assert parish_names('União das Freguesias de Souselas e Botão') == [
        'Souselas', 'Botão']
    assert parish_names('União das Freguesias de Coimbra (Sé Nova, Santa Cruz, '
                        'Almedina e São Bartolomeu)') == [
        'Coimbra', 'Sé Nova', 'Santa Cruz', 'Almedina', 'São Bartolomeu']
    assert parish_names('Eiras') == ['Eiras']
    print('self-test ok')


def extract(pbf):
    import osmium
    from shapely import wkb
    from shapely.geometry import LineString, Point
    from shapely.prepared import prep

    wkbf = osmium.geom.WKBFactory()
    district, municipalities, parishes = None, [], []
    for a in (osmium.FileProcessor(pbf)
              .with_areas(osmium.filter.TagFilter(('boundary', 'administrative')))
              .with_filter(osmium.filter.EntityFilter(osmium.osm.AREA))):
        if a.from_way() or a.tags.get('admin_level') not in ('6', '7', '8'):
            continue
        try:
            g = wkb.loads(wkbf.create_multipolygon(a), hex=True)
        except Exception:
            continue
        name = a.tags.get('name', '')
        if a.tags['admin_level'] == '6' and name == DISTRICT:
            district = g
        elif a.tags['admin_level'] == '7':
            municipalities.append((name, g))
        elif a.tags['admin_level'] == '8' and name:
            parishes.append((name, g.representative_point()))
    assert district is not None, 'district boundary not found'
    municipalities = [(n, prep(g), g.bounds) for n, g in municipalities
                      if district.contains(g.representative_point())]
    pd, (minx, miny, maxx, maxy) = prep(district), district.bounds

    def municipality(pt):
        for n, pg, (a, b, c, d) in municipalities:
            if a <= pt.x <= c and b <= pt.y <= d and pg.contains(pt):
                return n
        return None

    streets, places = defaultdict(list), []
    # Parish (freguesia) names are often the postal locality ('Souselas');
    # merged parishes are split into their old names.
    for name, pt in parishes:
        m = municipality(pt) if pd.contains(pt) else None
        if m:
            places.extend((p, m, 'parish') for p in parish_names(name))
    for o in (osmium.FileProcessor(pbf).with_locations()
              .with_filter(osmium.filter.KeyFilter('highway', 'place'))):
        name = o.tags.get('name')
        if not name:
            continue
        try:
            if o.is_node() and o.tags.get('place') in PLACES:
                pt = Point(o.location.lon, o.location.lat)
            elif (o.is_way() and o.tags.get('highway')
                  and not SKIP.match(o.tags['highway'])):
                coords = [(n.lon, n.lat) for n in o.nodes]
                if len(coords) < 2:
                    continue
                pt = LineString(coords).interpolate(0.5, normalized=True)
            else:
                continue
        except osmium.InvalidLocationError:
            continue
        if not (minx <= pt.x <= maxx and miny <= pt.y <= maxy) or not pd.contains(pt):
            continue
        m = municipality(pt)
        if m is None:
            continue
        if o.is_node():
            places.append((name, m, o.tags['place']))
        else:
            streets[(m, name)].append((pt.y, pt.x))
    return streets, places, [n for n, _, _ in municipalities]


def write(path, header, rows):
    OUT.mkdir(parents=True, exist_ok=True)
    with open(path, 'w', newline='', encoding='utf-8') as f:
        w = csv.writer(f, delimiter='\t', lineterminator='\n')
        w.writerow(header)
        w.writerows(sorted(rows))


def main():
    if sys.argv[1:] == ['--self-test']:
        return self_test()
    self_test()
    streets, places, municipalities = extract(sys.argv[1])
    table = unambiguous(streets)
    write(OUT / 'coimbra_streets.tsv', ['municipality', 'street', 'lat', 'lon'],
          [(m, s, f'{lat:.5f}', f'{lon:.5f}') for (m, s), (lat, lon) in table.items()])
    pt = place_table(places, municipalities)
    write(OUT / 'coimbra_places.tsv', ['place', 'municipality'], pt.items())
    print(f'{len(municipalities)} municipalities, {len(table)} streets, '
          f'{len(pt)} places')


if __name__ == '__main__':
    main()
