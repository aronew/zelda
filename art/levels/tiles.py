"""Turns rooms of the world generator (area_one.json) into one piece of ground.
The rooms are laid door on door, their tiles melted together and the corners broken off. What the generator decided stays: where the courts lie, how wide the ways are, where the drops cut in."""
import json, math, os, random
import shapely
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import prepare
ROOMS = {r["id"]: r for r in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "area_one.json")))["rooms"]}
parts = lambda g: [q for q in getattr(g, "geoms", [g]) if q.geom_type == "Polygon" and not q.is_empty]

def tiles(at, chars=".S"):
    """at: room -> where its corner lies. Rows of floor tiles as boxes, joined."""
    out = []
    for i, (ox, oz) in at.items():
        for z, row in enumerate(ROOMS[i]["rows"]):
            x = 0
            while x < len(row):
                if row[x] not in chars: x += 1; continue
                a = x
                while x < len(row) and row[x] in chars: x += 1
                out.append(box(ox+a, oz+z, ox+x, oz+z+1))
    return unary_union(out)

def melt(g, grow=.22, small=4.0):
    """Round where tiles were square: bites and teeth of one tile go, courts, ways and every cut two tiles wide stay."""
    g = g.buffer(.55, join_style=2).buffer(-.55, join_style=2); g = g.buffer(-1.05).buffer(1.05); g = g.buffer(.85).buffer(-.85+grow)
    big = g.buffer(-3.4).buffer(3.4)                                 # corners of big courts are broken off further
    g = unary_union([big]+[q.buffer(.02) for q in parts(g.difference(big)) if q.area > 4.2])
    return unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > small]) for p in parts(g) if p.area > 8])

def crumble(ring, seed, calm, step=1.25, rough=.28, sway=.75):
    """A chipped rim: a point every step or so, pushed in or out a little; along big courts it also wanders slowly. calm: where it must not (the ways)."""
    r = random.Random(seed); line = LineString(ring.coords); n = max(6, round(line.length/step)); out = []; waves = [(r.uniform(5, 9), r.uniform(0, 6.3), r.uniform(.5, 1)), (r.uniform(10, 17), r.uniform(0, 6.3), r.uniform(.7, 1.1))]
    for k in range(n):
        s = (k+r.uniform(-.28, .28))/n*line.length; p, q = line.interpolate(s % line.length), line.interpolate((s+.05) % line.length); tx, ty = q.x-p.x, q.y-p.y; l = math.hypot(tx, ty) or 1
        slow = 0 if calm.distance(p) < 1.6 else sway*sum(a*math.sin(2*math.pi*s/w+f) for w, f, a in waves)/1.7; d = r.uniform(-rough, rough)*(1.4 if r.random() < .12 else 1)+slow
        out.append((round(p.x-ty/l*d, 3), round(p.y+tx/l*d, 3)))
    return out
def chipped(g, seed=1, calm=None):
    calm = calm if calm is not None else g.difference(g.buffer(-2.6).buffer(2.7)); out = []
    for i, p in enumerate(parts(g)):
        q = Polygon(crumble(p.exterior, seed*100+i, calm), [crumble(h, seed*100+50+j, calm, 1.0, .2, 0) for j, h in enumerate(p.interiors)]).buffer(0); out += parts(q)
    return unary_union(out)
def scatter(area, n, apart, seed, taken=(), weight=None, tries=40):
    """Points in an area, never closer than apart to each other or to what is taken."""
    r = random.Random(seed); out = []; x0, y0, x1, y1 = area.bounds; miss = 0; prepare(area)
    while len(out) < n and miss < n*tries:
        p = (r.uniform(x0, x1), r.uniform(y0, y1)); miss += 1
        if not area.contains(Point(p)) or any(math.dist(p, q) < apart for q in out) or any(math.dist(p, q[:2]) < q[2] for q in taken): continue
        if weight and r.random() > weight(*p): continue
        out.append((round(p[0], 2), round(p[1], 2)))
    return out
