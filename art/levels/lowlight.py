"""Lowlight, the first area of the fresh start, first stretch: the landing, the leaf court, the hearth in the middle, and two ways out from it.
The whole area as a plan is in area_one.py; this is the ground of its bright half. x to the right, z towards the camera, in game units.
A dash carries 4.5 and the landing forgives about 1.1 more, so every gap here is under 4 (cross it) or over 6.4 (do not even try).
Where people lived there is a hearth; round it stand three bowls, each on the side its light belongs to. The dark is north.
python3 art/levels/lowlight.py checks the gaps. art/blender/build_area.py lowlight builds it."""
import math, random
from shapely.geometry import Polygon, Point
from viaduct import court, rect, frame
SIZE = (104, 92)
COURTS = {
    "start": court(38, 85.7, 4.6, 3.4, 11, 22, 2.4, .3), "step": court(39.2, 77.9, 2.7, 2.1, 12, 16, 2.3, .2),
    "leaf": court(38, 66, 10.0, 7.5, 13, 36, 2.6, .4), "hearth": court(50, 44, 13.0, 9.5, 14, 44, 2.6, .35),
    "thorn": court(88, 44, 13.5, 10.5, 15, 46, 2.7, .4), "roost": court(19, 40, 13.0, 10.2, 16, 46, 2.6, .4), "lookout": court(34.5, 17, 6.0, 4.6, 17, 26, 2.4, .3),
    "stone": court(42.2, 25.2, 2.0, 2.6, 18, 14, 2.2, .2),                         # from the lookout back to the hearth
    "under": court(19, 65, 4.3, 3.5, 19, 20, 2.4, .3),                               # under leaves, between the leaf court and the roost
    "flame": court(68.6, 32.4, 2.5, 2.5, 20, 16, 2.2, .2), "behind": court(76.9, 29.2, 3.1, 2.6, 21, 18, 2.3, .2),     # what you can see, and the way to it that you cannot
    "past": court(60.2, 68.0, 4.0, 3.4, 22, 20, 2.4, .3)}                           # behind the thorns: the next stretch begins here
BRIDGES = {"in": (rect(43.0, 51.6, 47.2, 61.4), "z"), "east": (rect(61.0, 42.0, 76.4, 46.0), "x"), "west": (rect(29.8, 42.0, 38.8, 46.0), "x"), "north": (rect(47.8, -6, 52.2, 36.4), "z"), "up": (rect(27.0, 18.2, 31.0, 34.2), "z"),
    "low1": (rect(21.6, 64.2, 29.8, 67.2), "x"), "low2": (rect(17.4, 48.2, 20.6, 63.2), "z"), "low3": (rect(77.0, 29.8, 80.0, 37.0), "z"), "south": (rect(58.0, 49.4, 62.2, 66.4), "z")}
BRIDGES = {k: (rect(min(q[0][0], q[2][0]), min(q[0][1], q[2][1]), max(q[0][0], q[2][0]), max(q[0][1], q[2][1])), d) for k, (q, d) in BRIDGES.items()}
EXITS = {}
# ---------------------------------------------------------------- who and what is where
GROUPS = [
    {"id": "leaf1", "place": "leaf", "who": [("wick", 36.4, 66.4)]},                                              # one heap is alive
    {"id": "leaf2", "place": "leaf", "who": [("wick", 42.8, 61.6), ("wick", 45.4, 65.0)]},
    {"id": "thorn1", "place": "thorn", "who": [("burr", 80.4, 42.4)]},                                            # the first thorn bush that rolls, alone
    {"id": "thorn2", "place": "thorn", "who": [("burr", 88.6, 38.2), ("wick", 84.6, 49.6)]},
    {"id": "thorn3", "place": "thorn", "who": [("burr", 94.4, 47.4), ("wick", 91.0, 43.0), ("burr", 95.2, 39.4)]},
    {"id": "roost1", "place": "roost", "who": [("mock", 27.4, 41.4)]},                                            # the first raven that is none, alone
    {"id": "roost2", "place": "roost", "who": [("mock", 20.4, 35.4), ("wick", 22.0, 45.6)]},
    {"id": "roost3", "place": "roost", "who": [("mock", 13.2, 44.6), ("wick", 14.4, 38.4), ("mock", 16.4, 33.6)]}]
LEAVES = [(33.0, 62.6), (31.2, 69.0), (40.2, 70.2), (44.0, 69.4), (34.6, 71.2), (96.2, 50.6), (80.6, 51.0), (25.2, 36.2), (10.6, 45.2), (46.2, 51.2)]        # heaps that are only heaps
THORNS = [(84.0, 36.8), (98.4, 43.8), (91.6, 51.4), (78.9, 48.9), (86.4, 53.0)]                                          # and bushes that are only bushes
LAMPS = [
    # a lamp with someone beside it remembers. What they say is always a warning, and always before you need it
    {"id": "first", "at": (40.6, 84.2), "who": "Girl", "by": (39.0, 83.6), "face": -10, "say": "One of the leaf heaps was looking at me. Nobody believed me."},
    {"id": "hearth", "at": (53.6, 47.0), "who": "Keeper", "by": (55.0, 47.0), "face": 14, "say": "Three great lights fed this fire. They took them one night, and in the morning nobody came."},
    {"id": "east", "at": (68.4, 42.7), "who": "Reaper", "by": (67.0, 42.8), "face": -16, "say": "We cut the thorns back every evening. Every morning they stood closer."},
    {"id": "west", "at": (34.4, 42.7), "who": "Scribe", "by": (33.0, 42.9), "face": 18, "say": "Count the ravens. Then count them again."},
    {"id": "lookout", "at": (37.8, 15.8), "who": "Lookout", "by": (36.4, 15.6), "face": 64, "say": "That tree was not there yesterday."},
    {"id": "under", "at": (17.4, 63.6), "who": "Lighter", "by": (18.8, 63.4), "face": 6, "say": "They were cold, and we had so much light. We never asked."},
    # these catch by themselves when what sat round them is gone
    {"id": "leaf_a", "at": (32.4, 61.4), "group": "leaf1"}, {"id": "leaf_b", "at": (46.2, 69.0), "group": "leaf2"},
    {"id": "thorn_a", "at": (78.4, 38.2), "group": "thorn1"}, {"id": "thorn_b", "at": (87.6, 34.8), "group": "thorn2"}, {"id": "thorn_c", "at": (98.6, 49.0), "group": "thorn3"},
    {"id": "roost_a", "at": (26.6, 47.4), "group": "roost1"}, {"id": "roost_b", "at": (22.4, 31.6), "group": "roost2"}, {"id": "roost_c", "at": (8.2, 35.0), "group": "roost3"},
    # and these when a great light comes home
    {"id": "home_a", "at": (41.4, 47.8), "home": 1}, {"id": "home_b", "at": (60.4, 39.0), "home": 1}, {"id": "home_c", "at": (46.8, 37.4), "home": 2}, {"id": "home_d", "at": (53.2, 37.4), "home": 2}]
PLACES = [{"id": "landing", "name": "The Landing", "zone": (30, 74.6, 47, 92)}, {"id": "leaf", "name": "The Leaf Court", "zone": (26, 57.0, 50, 74.6)}, {"id": "hearth", "name": "The Cold Hearth", "zone": (36, 26.0, 64, 57.0)}, {"id": "thorn", "name": "The Thorn Yard", "zone": (71.4, 30, 104, 58)},
    {"id": "roost", "name": "The Roost", "zone": (4, 27.0, 33.4, 52)}, {"id": "lookout", "name": "The Lookout", "zone": (26, 10, 45.4, 27.0)}, {"id": "under", "name": "", "zone": (13, 52, 26, 71)}, {"id": "past", "name": "", "zone": (54, 57.0, 67, 74)}]
MARK = {"spawn": (36.6, 87.0), "groups": GROUPS, "leaves": LEAVES, "thorns": THORNS, "lamps": LAMPS, "places": PLACES, "hearth": (50, 44), "rest": [(50, 44)], "home": (50.0, 48.6), "bowls": {"thorn": (56.9, 41.2), "roost": (43.1, 41.2), "last": (55.0, 51.2)},
    "cages": {"thorn": (98.0, 43.8), "roost": (9.2, 40.4)}, "gate": (50, 18.5), "wall": (60.1, 59.0), "hart": (56.6, 13.4), "flame": (68.4, 32.2)}
# ---------------------------------------------------------------- what stands about
PILLARS = [(35.2, 86.6, 1.0, .8), (41.6, 87.0, .7, .7), (30.4, 64.0, 1.9, .9), (45.6, 71.4, 1.1, .85), (42.0, 59.4, 1.8, .85),
    (39.4, 39.4, 2.5, .95), (58.8, 49.8, 2.3, .95), (40.6, 50.4, 1.3, .9), (46.3, 34.7, 2.6, .95), (53.7, 34.7, 2.2, .95), (57.0, 51.9, 1.5, .85),
    (76.8, 41.0, 2.2, .95), (76.8, 47.0, 1.4, .95), (92.4, 34.6, 2.3, .95), (100.4, 47.6, 1.7, .95), (81.2, 53.0, 1.2, .9), (96.6, 53.0, 2.0, .95),
    (30.2, 40.6, 1.8, .95), (30.4, 47.4, 2.4, .95), (8.0, 47.2, 1.4, .95), (12.6, 31.8, 2.1, .95), (25.4, 31.4, 2.3, .95),
    (30.2, 15.2, 1.6, .85), (39.0, 18.8, .9, .8), (62.8, 66.2, 1.3, .85)]
WALLS = [([(32.0, 59.8), (35.4, 59.0)], .55), ([(28.4, 68.6), (29.4, 71.2)], .5), ([(38.2, 45.4), (38.8, 47.6)], .5), ([(55.6, 35.4), (59.0, 37.0)], .7), ([(41.2, 36.8), (44.6, 35.4)], .6), ([(43.0, 53.0), (40.8, 51.8)], .5),
    ([(83.0, 34.2), (86.0, 33.9)], .6), ([(89.4, 33.9), (91.4, 34.2)], .5), ([(101.0, 40.6), (101.2, 44.0)], .6), ([(83.4, 54.1), (88.6, 54.3)], .5), ([(6.5, 38.2), (6.4, 42.0)], .6), ([(14.4, 30.3), (18.0, 30.0)], .6), ([(21.4, 49.8), (25.0, 48.9)], .5), ([(33.6, 12.8), (36.0, 12.7)], .5)]
ROCKS = [(29.4, 66.0, .9, .8, .5), (39.4, 41.2, .9, .8, .6), (61.4, 41.2, .8, .8, .5), (75.8, 49.4, 1.2, 1.0, .9), (99.6, 38.4, 1.1, .9, .8), (90.6, 53.6, .9, .7, .5), (7.4, 44.6, 1.0, .9, .7), (28.6, 36.0, 1.1, .9, .7), (16.0, 49.2, .9, .7, .5), (39.6, 14.6, .8, .7, .5),
    (40.8, 77.0, .6, .6, .4), (16.0, 63.2, .7, .6, .5), (75.6, 28.4, .8, .7, .5), (57.4, 68.6, .9, .8, .6)]
TREES = [(35.0, 84.2, 3.2, .28), (31.0, 60.9, 3.6, .33), (43.2, 72.0, 3.0, .28), (47.2, 66.8, 3.3, .30), (30.0, 71.4, 2.8, .26), (40.0, 48.6, 3.3, .31), (60.0, 37.2, 3.4, .31), (79.0, 35.4, 3.0, .28), (99.8, 51.8, 3.3, .31), (77.2, 52.0, 2.9, .28),
    (7.0, 37.0, 3.6, .34), (10.8, 48.8, 3.4, .32), (20.6, 30.8, 3.8, .35), (28.6, 48.8, 3.5, .33), (26.8, 34.0, 3.1, .29), (31.4, 20.0, 3.0, .28), (16.0, 66.6, 2.9, .27), (75.4, 30.6, 2.7, .25), (57.4, 66.0, 3.0, .28)]
SETS = [("hearth", 50, 44), ("statue", 43.4, 37.7), ("candles", 44.9, 38.2, 6), ("candles", 47.0, 47.4, 5), ("bench", 58.4, 46.4), ("banner", 45.0, 35.0, 2.7, 0), ("banner", 55.0, 35.0, 2.6, 2), ("banner", 41.8, 85.6, 2.3, 0), ("cairn", 36.2, 84.0, 0), ("cairn", 61.2, 43.0, 0),
    ("cairn", 38.8, 61.0, 0), ("statue", 85.0, 34.9), ("candles", 83.4, 35.6, 4), ("banner", 77.0, 40.2, 2.4, 1), ("cairn", 93.4, 52.8, 0), ("crate", 79.4, 52.6, .8), ("crate", 80.3, 53.0, .6), ("barrel", 78.4, 51.2), ("cage", 34.0, 13.6), ("candles", 38.8, 16.2, 5), ("banner", 30.4, 41.6, 2.3, 1), ("cairn", 13.2, 48.6, 0),
    ("crate", 32.8, 14.4, .7), ("barrel", 31.8, 14.8), ("candles", 18.2, 63.4, 6), ("candles", 69.6, 31.4, 6), ("candles", 67.2, 31.0, 4), ("banner", 60.4, 71.0, 2.4, 2)]
_floor = [Polygon(q).buffer(0) for q in COURTS.values()]
def _aside(x, z, r):
    """Out of the mouth of every way: nothing stands where people come in."""
    for q, d in BRIDGES.values():
        x0, z0, x1, z1 = q[0][0], q[0][1], q[2][0], q[2][1]; along, across, a0, a1, c0, c1 = (z, x, z0, z1, x0, x1) if d == "z" else (x, z, x0, x1, z0, z1)
        if a0-2.6-r < along < a1+2.6+r and c0-.1-r < across < c1+.1+r: across = c0-.1-r if across < (c0+c1)/2 else c1+.1+r; x, z = (across, z) if d == "z" else (x, across)
    return x, z
def _in(x, z, m, r=.5):
    """Set back on the stone, at least m from the edge of its own court."""
    x, z = _aside(x, z, r); c = min(_floor, key=lambda g: g.distance(Point(x, z))).buffer(-m); q = Point(x, z)
    if not c.contains(q): q = c.exterior.interpolate(c.exterior.project(q)); q = Point(*_aside(q.x, q.y, r))
    return round(q.x, 2), round(q.y, 2)
PILLARS = [(*_in(x, z, .72, .65), h, w) for x, z, h, w in PILLARS]; TREES = [(*_in(x, z, .62, .45), h, r) for x, z, h, r in TREES]; ROCKS = [(*_in(x, z, .5, .6), *q) for x, z, *q in ROCKS]
SETS = [(n, x, z, *q) if n == "hearth" else (n, *_in(x, z, .5 if n == "banner" else .7, {"statue": .95, "bench": 1.25}.get(n, .45)), *q) for n, x, z, *q in SETS]; WALLS = [([_aside(*a, .45), _aside(*b, .45)], h) for (a, b), h in WALLS]
r_ = random.Random(3); clear_ = [Polygon(q).buffer(.6) for q, _ in BRIDGES.values()]
def rim(name, n, inside=0.0):
    """Ivy along the edge of a court, never where a way comes in."""
    p = Polygon(COURTS[name]); out = []
    for k in range(n):
        q = p.exterior.interpolate((k+r_.uniform(-.25, .25))/n, normalized=True); x, z = q.x+(p.centroid.x-q.x)*inside, q.y+(p.centroid.y-q.y)*inside
        if not any(c.contains(Point(x, z)) for c in clear_): out.append((round(x, 2), round(z, 2), round(r_.uniform(1.1, 1.9), 2), r_.randint(40, 66)))
    return out
IVY = rim("start", 7)+rim("step", 4)+rim("leaf", 17)+rim("leaf", 9, .12)+rim("hearth", 18)+rim("thorn", 19)+rim("roost", 18)+rim("lookout", 10)+rim("stone", 4)+rim("under", 7)+rim("flame", 5)+rim("behind", 6)+rim("past", 8) \
    + [(x, z+.1, .8, 38) for x, z, h, _ in PILLARS if h > 1.2]+[((a[0]+b[0])/2, (a[1]+b[1])/2+.2, 1.5, 60) for (a, b), _ in WALLS]+[(44.4, 56.2, 1.3, 46), (66.0, 45.8, 1.6, 52), (72.6, 42.2, 1.5, 50), (48.0, 29.4, 1.4, 50), (52.0, 24.4, 1.4, 48), (27.2, 27.0, 1.4, 48), (30.8, 23.4, 1.3, 44), (58.2, 54.4, 1.4, 56), (62.0, 62.6, 1.3, 44)]
def blades(name, n):
    p = Polygon(COURTS[name]).buffer(-1.0); out = []
    while len(out) < n:
        x, z = r_.uniform(p.bounds[0], p.bounds[2]), r_.uniform(p.bounds[1], p.bounds[3])
        if p.contains(Point(x, z)): out.append((round(x, 2), round(z, 2)))
    return out
GRASS = blades("start", 4)+blades("leaf", 12)+blades("hearth", 9)+blades("thorn", 16)+blades("roost", 13)+blades("lookout", 5)+blades("under", 4)+blades("past", 4)+blades("behind", 2)+[(45.0, 56.0), (70.4, 44.2), (50.6, 28.6), (29.2, 26.0)]
FORE = frame(38, 84, ("bramble", -8.4, -5.0, 8.6, 3.6, 0, 0), ("ivy", 9.0, 4.6, 7.4, 3.6, 4, 1)) + frame(38, 66, ("claw", -10.4, 4.6, 7.6, 3.8, 0, 0), ("bramble", 9.8, -5.8, 8.4, 3.6, 0, 1)) + frame(50, 45, ("bramble", -10.6, -6.0, 8.6, 3.6, 0, 1), ("ivy", 10.8, 5.0, 7.6, 3.6, 4, 1)) \
    + frame(88, 44, ("claw", 10.8, 4.8, 7.6, 3.8, 0, 1), ("bramble", -9.8, -6.4, 8.8, 3.6, 0, 0), ("bramble", 9.8, -6.6, 8.4, 3.6, 0, 1)) + frame(19, 40, ("claw", -10.8, 4.6, 7.8, 3.8, 0, 0), ("ivy", 10.4, 5.0, 7.4, 3.6, 4, 1), ("bramble", 7.6, -6.6, 8.4, 3.6, 0, 1)) \
    + frame(35, 17, ("bramble", -8.8, -4.8, 8.4, 3.6, 0, 0)) + frame(69, 44, ("bramble", -1.0, -4.8, 8.4, 3.6, 0, 1)) + frame(50, 25, ("claw", -8.6, -3.4, 7.6, 3.8, 0, 0), ("bramble", 8.2, -4.0, 8.2, 3.6, 0, 1)) + frame(60, 67, ("bramble", 7.0, -4.6, 8.2, 3.6, 0, 1))
PERCHES = [(37.0, 83.4), (33.6, 65.4), (41.4, 67.6), (36.0, 62.0), (46.0, 41.0), (52.4, 40.0), (47.4, 50.2), (58.6, 44.6), (43.4, 47.8), (56.6, 38.4), (82.0, 40.0), (86.4, 46.6), (92.6, 49.6), (90.4, 36.6), (96.4, 41.4),
    (24.6, 42.8), (17.6, 42.0), (22.6, 38.0), (11.4, 36.0), (16.8, 47.2), (25.0, 45.6), (10.8, 42.8), (32.8, 17.4), (36.2, 19.6), (50.8, 24.2), (59.4, 68.6), (41.0, 25.2)]
SOLIDS = [(*l["at"], .22, .22) for l in LAMPS]+[(x, z, .42, .42) for x, z in MARK["bowls"].values()]+[(x, z, 1.0, .9) for x, z in MARK["cages"].values()]
IVY_GATES = {"gate": MARK["gate"], "wall": MARK["wall"]}             # what no feet get past yet
COVERS = [{"name": "low", "zone": (21.6, 62.6, 5.9, 5.6), "blobs": [(19.6, 64.2, 10.4), (25.2, 65.6, 7.0), (18.8, 58.6, 6.6)]}, {"name": "behind", "zone": (78.0, 30.4, 4.0, 4.6), "blobs": [(77.6, 28.8, 8.4), (78.8, 33.2, 6.2)]}]
SPOTS = {"start": (38, 86), "leaf": (38, 66), "hearth": (50, 48.6), "thorn": (88, 44), "roost": (19, 40), "lookout": (34.5, 17), "under": (19, 65), "flame": (68.4, 32.4), "behind": (77.4, 29.4), "stone": (42.2, 25.4), "north": (50, 21), "past": (60.2, 68), "beyond": (50, 12)}
PROMISE = {"walk": ["start"], "not_yet": [k for k in SPOTS if k != "start"], "leap": [k for k in SPOTS if k not in ("past", "beyond")], "fire": ["past", "beyond"],
    "feet": [("leaf", "hearth"), ("hearth", "thorn"), ("hearth", "roost"), ("roost", "lookout"), ("leaf", "under"), ("under", "roost"), ("thorn", "behind"), ("hearth", "north")]}

if __name__ == "__main__":
    from shapely.ops import unary_union
    F = {k: Polygon(v).buffer(0) for k, v in COURTS.items()}; F.update({"~"+k: Polygon(q) for k, (q, _) in BRIDGES.items()}); names = list(F); bad = 0
    # what is walkable without stopping counts as one piece; the locks cut two bridges in half
    F["~south"], F["~past"] = Polygon(rect(58, 49.4, 62.2, 58.4)), Polygon(rect(58, 59.6, 62.2, 66.4)); F["~north"], F["~far"] = Polygon(rect(47.8, 19.1, 52.2, 36.4)), Polygon(rect(47.8, -6, 52.2, 17.9)); whole = unary_union([g for k, g in F.items()]); parts = list(whole.geoms); parts.sort(key=lambda g: -g.area)
    tag = lambda g: "+".join(k for k in F if g.intersects(F[k].buffer(-.4)))
    for i, a in enumerate(parts):
        for b in parts[i+1:]:
            d = a.distance(b)
            if d < 9: ok = d < 4 or d > 5.9; bad += not ok; print("%s %.1f  %s | %s" % ("  " if ok else "!!", d, tag(a)[:60], tag(b)[:60]))
    for a, others in {"flame": ["thorn", "~east", "hearth", "~east"], "past": ["leaf", "hearth", "~in"], "~past": ["leaf", "hearth", "~in"], "~far": ["stone", "lookout"]}.items():      # what must stay out of reach from here
        for b in others:
            d = F[a].distance(F[b]); ok = d > 5.9; bad += not ok; print("%s %.1f  %s must stay out of reach of %s" % ("  " if ok else "!!", d, a, b))
    for k, ends in {"in": "hearth leaf", "east": "hearth thorn", "west": "hearth roost", "north": "hearth", "up": "roost lookout", "low1": "leaf under", "low2": "under roost", "low3": "thorn behind", "south": "hearth past"}.items():
        q, d = BRIDGES[k]; wide = q[2][0]-q[0][0] if d == "z" else q[2][1]-q[0][1]
        for c in ends.split():
            a = Polygon(q).intersection(Polygon(COURTS[c])).area/wide
            if a < .9: bad += 1; print("!! the way %s reaches only %.1f into %s" % (k, a, c))
    solid = [(x, z, .75) for x, z, *_ in PILLARS]+[(x, z, .5) for x, z, *_ in TREES]+[(x, z, .6) for x, z, *_ in ROCKS]+[(x, z, {"hearth": 2.6, "statue": .95, "bench": 1.2, "crate": .5, "cage": .5}.get(n, .4)) for n, x, z, *_ in SETS if n not in ("candles",)]
    for n, (x, z) in [(l["id"], l["at"]) for l in LAMPS]+[("bowl", v) for v in MARK["bowls"].values()]+[("cage", v) for v in MARK["cages"].values()]+[(g["id"], w[1:]) for g in GROUPS for w in g["who"]]+[("heap", q) for q in LEAVES+THORNS]+[("home", MARK["home"]), ("spawn", MARK["spawn"])]:
        for a, b, r in solid:                     # (walls are thin and stand at the rims)
            if math.dist((x, z), (a, b)) < r+.45: bad += 1; print("!! in each other's way:", n, (x, z), (a, b))
    for l in LAMPS+[{"id": k, "at": v} for k, v in {**MARK["bowls"], **MARK["cages"], "flame": MARK["flame"]}.items()]+[{"id": g["id"], "at": w[1:]} for g in GROUPS for w in g["who"]]+[{"id": "heap", "at": p} for p in LEAVES+THORNS]+[{"id": "perch", "at": p} for p in PERCHES]+[{"id": "set "+s[0], "at": s[1:3]} for s in SETS]+[{"id": "pillar", "at": p[:2]} for p in PILLARS]+[{"id": "tree", "at": p[:2]} for p in TREES]+[{"id": "rock", "at": p[:2]} for p in ROCKS]:
        p = Point(l["at"]); d = whole.exterior.distance(p) if whole.geom_type == "Polygon" else min(g.exterior.distance(p) for g in parts)
        if not whole.contains(p) or d < .45: bad += 1; print("!! off the floor or on its edge:", l["id"], l["at"], round(d, 2))
    print("floor %.0f square units, %d pieces, %s" % (whole.area, len(parts), "GAPS HOLD" if not bad else "%d WRONG" % bad))
