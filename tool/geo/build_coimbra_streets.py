"""Builds the offline street-position tables for Coimbra district from OSM.

Outputs (tab-separated, UTF-8, sorted, one header line):
  assets/geo/coimbra_streets.tsv  municipality, street, lat, lon
  assets/geo/coimbra_places.tsv   place, municipality

Only streets whose name is unique in their municipality are written: a name
whose ways (of any highway type, tracks and footpaths included) lie more than
~300 m apart, or span more than 2 km, is left out, so the app never guesses.
Places map a postal locality ('Souselas') to its municipality. Names are
compared after normalisation against places of all Portugal: a name shared,
at the same or a higher rank, with a place outside the district or in another
municipality ('Pombal', 'Covelo'/'Covêlo') is left out.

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


MAX_EXTENT_M = 2000  # a street longer than this has no useful single point


def unambiguous(streets):
    """{(municipality, name): [((lat, lon), usable)]} →
    {(municipality, name): (lat, lon)}.

    Every named way counts when deciding ambiguity, tracks and footpaths
    included; only [usable] (street-type) ways give the position. A name is
    kept when, after normalisation, all its ways in the municipality form one
    cluster no wider than MAX_EXTENT_M and at least one is usable. The
    position is the mean of the usable way midpoints."""
    by_key = defaultdict(list)
    names = defaultdict(set)
    for (m, name), ways in streets.items():
        by_key[(m, norm(name))].extend(ways)
        if any(u for _, u in ways):
            names[(m, norm(name))].add(name)
    out = {}
    for key, ways in by_key.items():
        pts = [p for p, _ in ways]
        usable = [p for p, u in ways if u]
        if not usable or len(clusters(pts)) != 1:
            continue
        if max(metres(a, b) for a in pts for b in pts) > MAX_EXTENT_M:
            continue
        name = sorted(names[key])[0]  # deterministic display name
        out[(key[0], name)] = (
            round(sum(p[0] for p in usable) / len(usable), 5),
            round(sum(p[1] for p in usable) / len(usable), 5),
        )
    return out


def parish_names(name):
    """'União das Freguesias de Souselas e Botão' and 'Souselas e Botão' →
    ['Souselas', 'Botão'] (merged parishes keep their old names)."""
    m = re.match(r'^União das Freguesias d[eoa]s?\s+(.*)$', name)
    parts = re.split(r'\s*[,()]\s*|\s+e\s+', m.group(1) if m else name)
    return [p.strip() for p in parts if p.strip()]


# Postal localities are municipalities, parishes, cities, towns or villages;
# a hamlet of the same name elsewhere must not make the name ambiguous.
RANK = {'municipality': 4, 'parish': 3, 'city': 3, 'town': 3, 'village': 2,
        'suburb': 2, 'quarter': 1, 'neighbourhood': 1, 'hamlet': 0,
        'locality': 0, 'isolated_dwelling': 0}


def place_key(name):
    """Uppercase, no diacritics, single spaces: 'Covêlo' == 'Covelo'."""
    s = unicodedata.normalize('NFKD', name.upper())
    s = ''.join(c for c in s if not unicodedata.combining(c))
    return ' '.join(re.sub(r'[^A-Z0-9]+', ' ', s).split())


def place_table(places):
    """[(place, municipality or None, kind)] → {place: municipality}.

    [places] covers all of Portugal; None means outside the district. Names
    are compared after normalisation. Only the highest-ranked kind of a name
    counts; the name is kept only when every entry at that rank lies in the
    same municipality of the district (so 'Pombal', a municipality in
    Leiria, never maps to a Coimbra hamlet)."""
    best = {}
    for p, m, kind in places:
        k, r = place_key(p), RANK[kind]
        if k not in best or r > best[k][0]:
            best[k] = (r, {m}, {p})
        elif r == best[k][0]:
            best[k][1].add(m)
            best[k][2].add(p)
    return {
        sorted(names)[0]: next(iter(ms))
        for _, (_, ms, names) in best.items()
        if len(ms) == 1 and None not in ms
    }


def self_test():
    assert norm('Rua da Sofia') == norm('RUA SOFIA') == 'RUA SOFIA'
    assert norm('Praça 8 de Maio') == 'PRACA 8 MAIO'
    assert 110 < metres((40.2, -8.4), (40.201, -8.4)) < 112
    assert len(clusters([(40.2, -8.4), (40.2005, -8.4)])) == 1
    assert len(clusters([(40.2, -8.4), (40.3, -8.4)])) == 2
    # chained: a-b and b-c close, a-c far → one street
    assert len(clusters([(40.2, -8.4), (40.3, -8.4), (40.2025, -8.4)], eps=300)) == 2
    assert len(clusters([(40.2, -8.4), (40.2025, -8.4), (40.205, -8.4)], eps=300)) == 1
    U, X = True, False  # way usable for a position / only counts for ambiguity
    t = unambiguous({
        ('Coimbra', 'Rua da Sofia'): [((40.21, -8.43), U), ((40.2102, -8.4302), U)],
        ('Coimbra', 'Rua da Escola'): [((40.21, -8.43), U)],
        ('Coimbra', 'Rua Escola'): [((40.31, -8.43), U)],  # same after norm
        ('Lousã', 'Rua da Escola'): [((40.11, -8.25), U)],
        # a same-name track 20 km away makes the street ambiguous (review 1)
        ('Coimbra', 'Rua da Mina'): [((40.21, -8.43), U), ((40.39, -8.43), X)],
        # a nearby footway counts for ambiguity but not for the position
        ('Coimbra', 'Rua Nova'): [((40.22, -8.44), U), ((40.2205, -8.44), X)],
        # only non-street ways → no position
        ('Coimbra', 'Caminho Velho'): [((40.23, -8.45), X)],
        # one chain 3 km long is too wide to place (review 6)
        ('Coimbra', 'Estrada Longa'): [((40.20 + i * 0.0025, -8.4), U)
                                       for i in range(12)],
    })
    assert t == {
        ('Coimbra', 'Rua da Sofia'): (40.2101, -8.4301),
        ('Lousã', 'Rua da Escola'): (40.11, -8.25),
        ('Coimbra', 'Rua Nova'): (40.22, -8.44),
    }, t
    p = place_table([
        ('Souselas', 'Coimbra', 'town'),
        ('Souselas', 'Tábua', 'hamlet'),
        ('Ribeira', 'Coimbra', 'village'),
        ('Ribeira', 'Lousã', 'village'),
        # outside the district (None) at a higher rank wins (review 2)
        ('Pombal', 'Oliveira do Hospital', 'hamlet'),
        ('Pombal', None, 'municipality'),
        ('Ferreira', 'Vila Nova de Poiares', 'village'),
        ('Ferreira', None, 'parish'),
        # equal after normalisation, different municipalities (review 3)
        ('Covêlo', 'Penacova', 'village'),
        ('Covelo', 'Tábua', 'village'),
        ('Coimbra', 'Coimbra', 'municipality'),
        ('Lousã', 'Lousã', 'municipality'),
    ])
    assert p == {'Souselas': 'Coimbra', 'Coimbra': 'Coimbra', 'Lousã': 'Lousã'}, p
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
    inside = [(n, g) for n, g in municipalities
              if district.contains(g.representative_point())]
    outside = {n for n, _ in municipalities} - {n for n, _ in inside}
    municipalities = [(n, prep(g), g.bounds) for n, g in inside]
    pd, (minx, miny, maxx, maxy) = prep(district), district.bounds

    def municipality(pt):
        for n, pg, (a, b, c, d) in municipalities:
            if a <= pt.x <= c and b <= pt.y <= d and pg.contains(pt):
                return n
        return None

    def where(pt):
        """Municipality inside the district, or None anywhere else."""
        if not (minx <= pt.x <= maxx and miny <= pt.y <= maxy):
            return None
        return municipality(pt) if pd.contains(pt) else None

    streets = defaultdict(list)
    # Places of all Portugal: a name is only usable if nothing of equal or
    # higher rank outside the district (or in another municipality) shares it.
    places = [(n, n, 'municipality') for n, _, _ in municipalities]
    places += [(n, None, 'municipality') for n in outside]
    # Parish (freguesia) names are often the postal locality ('Souselas');
    # merged parishes are split into their old names.
    for name, pt in parishes:
        m = where(pt)
        places.extend((p, m, 'parish') for p in parish_names(name))
    for o in (osmium.FileProcessor(pbf).with_locations()
              .with_filter(osmium.filter.KeyFilter('highway', 'place'))):
        name = o.tags.get('name')
        if not name:
            continue
        try:
            if o.is_node() and o.tags.get('place') in PLACES:
                pt = Point(o.location.lon, o.location.lat)
            elif o.is_way() and o.tags.get('highway'):
                coords = [(n.lon, n.lat) for n in o.nodes]
                if len(coords) < 2:
                    continue
                pt = LineString(coords).interpolate(0.5, normalized=True)
            else:
                continue
        except osmium.InvalidLocationError:
            continue
        m = where(pt)
        if o.is_node():
            places.append((name, m, o.tags['place']))
        elif m is not None:
            # Every named way counts for ambiguity; only street types give
            # the position.
            usable = not SKIP.match(o.tags['highway'])
            streets[(m, name)].append(((pt.y, pt.x), usable))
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
    pt = place_table(places)
    write(OUT / 'coimbra_places.tsv', ['place', 'municipality'], pt.items())
    print(f'{len(municipalities)} municipalities, {len(table)} streets, '
          f'{len(pt)} places')


if __name__ == '__main__':
    main()
