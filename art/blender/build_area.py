"""Dresses any floor plan as inked ruins over a drop: stonework, or with THEME = "field" earth and timber (field.py).
python art/blender/build_area.py viaduct      art/levels/<name>.py -> assets/models/<name>.glb + .json, assets/ui/map_<name>.png
python art/blender/build_area.py lowlight 2   a plan with PARTS is built in pieces, side by side: 0, 1, 2 ... each make <name>_<n>.glb, "data" makes the .json, the proof and the map
Needs bpy, numpy, scipy, shapely, pillow. Blender axes: x right, y away from the camera (= -z in the game), z up."""
import sys, os, math, random, json, base64, importlib, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "../levels")]
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from scipy.spatial import ConvexHull
import inkkit; from inkkit import *
from mathutils.bvhtree import BVHTree
NAME = sys.argv[1] if len(sys.argv) > 1 else "viaduct"; P = importlib.import_module(NAME); OUT = os.path.join(HERE, "../../assets"); T0 = time.time()
inkkit.CAM = Vector((0, .68, -.73)); THEME = getattr(P, "THEME", "stone"); inkkit.MATS += ["floor", "earth"]; reset(); R = random.Random(5)
if THEME == "field": import field
else: import stonework
STONE, DARK, FLOOR, EARTH = hexc("#786e59"), hexc("#565148"), hexc("#7b7056"), hexc("#554b3d")
CELL = 14.0; inks = {}; solid = [[], []]; colliders = []
PART = sys.argv[2] if len(sys.argv) > 2 else ""; BOX = P.PARTS[int(PART)] if PART.isdigit() else None
def mine(x, y):
    """Does this piece of ground belong to the file being built? Goes by the cell, so that the pieces meet without a seam."""
    if not PART: return True
    a, b = (int(x//CELL)+.5)*CELL, (int(-y//CELL)+.5)*CELL; return BOX is not None and BOX[0] <= a < BOX[2] and BOX[1] <= b < BOX[3]
def ink(x, y, kind="Stone"):
    k = (kind, int(x//CELL), int(-y//CELL))
    if k not in inks: inks[k] = Ink(len(inks)+1)
    return inks[k]
def remember(V, F): b = len(solid[0]); solid[0].extend(tuple(v) for v in V); solid[1].extend([b+k for k in f] for f in F)
def block(x, y, z, size, col=STONE, coll=False, ivy=True, kind="Stone", **kw):
    top = z+size[2]; inkkit.STEP[0] = .24 if top > -1 else .6
    if top < -1.1: kw.update(hatch=0 if top < -1.8 else min(1, kw.get("hatch", 2)), cracks=0, chops=min(4, kw.get("chops", 5)))       # half lost in the mist
    seed = R.randrange(10**6)
    if not mine(x, y) and not (PART == "data" and (coll or ivy and top > -1.6)): inkkit.STEP[0] = .16; return
    V, F, foot = ink(x, y, kind).chunk((x, y, z), size, col, seed, **kw); inkkit.STEP[0] = .16
    if ivy: remember(V, F)
    if coll: colliders.append(foot)

# ---------------------------------------------------------------- the floor, as one outline
flip = lambda pts: Polygon([(x, -z) for x, z in pts]); turn = lambda g: shapely.transform(g, lambda a: a*[1, -1])
bridges = {k: (flip(q), d) for k, (q, d) in P.BRIDGES.items()}; courts = [flip(c) for c in P.COURTS.values()]+([turn(P.FLOOR)] if hasattr(P, "FLOOR") else []); fall = flip(P.FALLING) if hasattr(P, "FALLING") else None
floor = unary_union(courts+[b for b, _ in bridges.values()]).buffer(0); deck = unary_union([b for b, _ in bridges.values()]).buffer(.02)
full, away = floor, None                                                 # full: all there is to walk on. away: what somebody else builds
if hasattr(P, "YARD"): away = turn(P.yard.ZONE); bridges = {k: v for k, v in bridges.items() if not away.contains(v[0])}; deck = unary_union([b for b, _ in bridges.values()]).buffer(.02); floor = floor.difference(away)
parts = list(floor.geoms) if floor.geom_type == "MultiPolygon" else [floor]

# paving: recursive cuts, slightly off square, clipped to the outline
slabs = []
def split(q, d=0):
    a, b, c, e = q; w, h = math.dist(a, b), math.dist(b, c)
    if w < 2.7 and h < 2.1 or d > 5 and w < 3.6 and h < 2.6 and R.random() < .5: slabs.append(q); return
    t = R.uniform(.36, .64); u = t+R.uniform(-.03, .03); L = lambda p, s, k: (p[0]+(s[0]-p[0])*k, p[1]+(s[1]-p[1])*k)
    if w > h*1.15: m, n = L(a, b, t), L(e, c, u); split((a, m, n, e), d+1); split((m, b, c, n), d+1)
    else: m, n = L(a, e, t), L(b, c, u); split((a, b, n, m), d+1); split((m, n, c, e), d+1)
split([(-1, 1), (P.SIZE[0], 1), (P.SIZE[0], -P.SIZE[1]), (-1, -P.SIZE[1])])
for lo, hi in ((1, 99), (-999, -P.SIZE[1])):                              # roads that leave the plan at the top or the bottom
    g = floor.intersection(shapely.box(-99, lo, 999, hi))
    if not g.is_empty: a, b, c, t = g.bounds; split([(a-.5, t+.5), (c+.5, t+.5), (c+.5, b-.5 if lo < 0 else 1), (a-.5, b-.5 if lo < 0 else 1)])
inner = floor.buffer(-.22); Z = .012
def draw(pts, w, gap=.1, wob=.012, taper=.12):
    """One brush line on the paving, only where there is paving."""
    g = LineString(pts).intersection(inner)
    for l in getattr(g, "geoms", [g]):
        if l.geom_type == "LineString" and l.length > .12 and mine(*l.coords[0]): c = list(l.coords); ink(*c[0], "Floor").stroke([(x, y, Z) for x, y in c], w, wob, taper, .26, gap)
def pave(poly, target=None):
    for q in slabs:
        g = Polygon(q).intersection(poly)
        for piece in getattr(g, "geoms", [g]):
            if piece.geom_type != "Polygon" or piece.area < .02: continue
            if not mine(q[0][0], q[0][1]) and not target: R.random(); R.random(); R.random(); continue          # the dice fall the same way in every part
            c = list(shapely.geometry.polygon.orient(piece).exterior.coords)[:-1]; tone = 1+R.uniform(-.055, .05); col = tuple(v*tone*k for v, k in zip(FLOOR, (1, 1+R.uniform(-.012, .012), 1+R.uniform(-.03, .02))))
            (target or ink(q[0][0], q[0][1], "Floor")).mesh([(x, y, 0) for x, y in c], [list(range(len(c)))], col, hull=0, mat="floor")
if THEME == "stone": pave(floor)
for q in slabs if THEME == "stone" else []:
    if not Polygon(q).intersects(inner): continue
    a, b, c, d = q; cen = tuple(np.mean(q, 0)); L = lambda p, s, k: (p[0]+(s[0]-p[0])*k, p[1]+(s[1]-p[1])*k); sx, sy = math.dist(a, b), math.dist(b, c); cor = [(a, b, d), (b, a, c), (c, d, b), (d, c, a)]
    for p, s in ((a, b), (b, c)): m1, m2 = L(p, s, .34), L(p, s, .67); j = lambda v: (v[0]+R.uniform(-.05, .05), v[1]+R.uniform(-.05, .05)); draw([p, j(m1), j(m2), s], R.uniform(.013, .021), .025, .010, .05)
    if R.random() < .34: p, s, t = R.choice(cor); k = R.uniform(.25, .5); m1, m2 = L(p, s, k*sy/sx if sx > sy else k), L(p, t, k); draw([m1, m2], .015, .1); draw([L(m1, cen, .07), L(m2, cen, .07)], .010, .2)
    for _ in range(R.choice((0, 1, 1))): p, s, t = R.choice(cor); k = R.uniform(.1, .26); draw([L(p, s, k/sx), L(L(p, s, k/sx*.7), L(p, t, k/sy*.7), .5), L(p, t, k/sy)], .014, 0)
    for _ in range(R.choice((0, 1, 1, 1, 2))):       # hatching, always the same hand direction
        p, s, t = R.choice(cor); o = L(p, cen, .36); n = R.randint(3, 7); l = R.uniform(.33, .85); an = math.radians(R.uniform(47, 56))
        for k in range(n): ll = l*R.uniform(.55, 1.15)/2; x, y = o[0]+k*R.uniform(.095, .13), o[1]+R.uniform(-.1, .1); draw([(x-math.cos(an)*ll, y-math.sin(an)*ll), (x+math.cos(an)*ll, y+math.sin(an)*ll)], .0085, .05, .004, .5)
    if R.random() < .3: p, s, t = R.choice(cor); k = L(p, s, R.uniform(.3, .7)); e = L(cen, t, R.uniform(-.2, .8)); draw([k]+[tuple(v+R.uniform(-.12, .12) for v in L(k, e, u)) for u in (.3, .6)]+[e], .012, .1, .01, .7)
    for _ in range(R.randint(0, 3)): x, y = cen[0]+R.uniform(-.35, .35)*sx, cen[1]+R.uniform(-.35, .35)*sy; draw([(x, y), (x+R.uniform(-.1, .1)+.07, y+R.uniform(-.06, .06))], .016, 0)

# ---------------------------------------------------------------- the rim, and the stone under it
def simple(g):
    """The same area in pieces without holes, none larger than a cell."""
    for q in getattr(g, "geoms", [g]):
        if q.geom_type != "Polygon" or q.area < .05: continue
        x0, y0, x1, y1 = q.bounds
        if not q.interiors and (not PART or max(x1-x0, y1-y0) <= CELL*1.5): yield q; continue
        a, b = (box(x0, y0, (x0+x1)/2, y1), box((x0+x1)/2, y0, x1, y1)) if x1-x0 > y1-y0 else (box(x0, y0, x1, (y0+y1)/2), box(x0, (y0+y1)/2, x1, y1)); yield from simple(q.intersection(a)); yield from simple(q.intersection(b))
def core(poly, top, bottom, inset, col):
    q = poly.buffer(-inset).simplify(.1)
    for g in simple(q):
        if not mine(*g.centroid.coords[0]): continue
        c = list(shapely.geometry.polygon.orient(g).exterior.coords)[:-1]; n = len(c); V = [(x, y, z) for z in (bottom, top) for x, y in c]; cx, cy = g.centroid.coords[0]
        ink(cx, cy).mesh(V, [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)], col, hull=0)
def along(line, step):
    s, L = 0, line.length
    while s < L-.2:
        l = min(step*R.uniform(.75, 1.3), L-s); a, b = line.interpolate(s), line.interpolate(s+l); s += l
        if math.dist(a.coords[0], b.coords[0]) > .2: yield (a.x, a.y), (b.x, b.y)
for part in parts if THEME == "stone" else []: core(part.difference(deck.buffer(.3)), -.35, -8, .55, shade(DARK, .5)); core(part, -.02, -.5, .16, shade(DARK, .7))
for ring in [q for part in parts for o in [shapely.geometry.polygon.orient(part)] for q in (o.exterior, *o.interiors)] if THEME == "stone" else []:
    for a, b in along(ring, 1.0):
        x, y = (a[0]+b[0])/2, (a[1]+b[1])/2; tx, ty = b[0]-a[0], b[1]-a[1]; l = math.hypot(tx, ty); n = (ty/l, -tx/l); yaw = math.atan2(ty, tx)
        if R.random() < .90: w = R.uniform(.46, .66); block(x-n[0]*.18, y-n[1]*.18, -.42, (l*1.02, w, .42+R.uniform(.03, .10)), shade(STONE, R.uniform(.88, 1.04)), chops=3, chop=.16, tilt=.03, yaw=yaw+R.uniform(-.05, .05), hatch=1, cracks=.6, ink=.021)
        else: block(x-n[0]*.32, y-n[1]*.32, -.5, (l*.8, .4, .36), shade(STONE, .8), chops=5, chop=.35, tilt=.15, yaw=yaw, hatch=1)
    for d, (z0, h, inset, step, k) in enumerate([(-1.75, 1.45, .34, 1.35, .86), (-3.6, 2.0, .62, 1.9, .70), (-6.4, 2.95, 1.0, 2.7, .55)]):
        for a, b in along(ring, step):
            x, y = (a[0]+b[0])/2, (a[1]+b[1])/2; tx, ty = b[0]-a[0], b[1]-a[1]; l = math.hypot(tx, ty); n = (ty/l, -tx/l)
            if n[1] > .45 or deck.contains(Point(x-n[0]*.3, y-n[1]*.3)): continue        # hidden from above, or under a bridge
            block(x-n[0]*(inset+.3), y-n[1]*(inset+.3), z0+R.uniform(-.2, .2), (l*1.08, 1.0+.2*d, h), shade(DARK, k*R.uniform(.9, 1.12)), chops=5, chop=.26, tilt=.10, yaw=math.atan2(ty, tx)+R.uniform(-.12, .12), hatch=2, cracks=1, taper=.05, ink=.022)

# ---------------------------------------------------------------- bridges: arches one way, piers the other
def pier(x, y, w, d, top, bottom=-9, col=DARK):
    z = top; k = 0
    while z > bottom: h = min(1.5+.35*k, z-bottom+.01); block(x+R.uniform(-.04, .04), y, z-h, (w*(1+.05*k), d*(1+.04*k), h), shade(col, (.92-.10*k)*R.uniform(.94, 1.06)), chops=3, chop=.13, tilt=.03, hatch=1, ink=.022); z -= h; k += 1
def arcade(x0, x1, y, depth, top, span, spring, col, w=1.0, bottom=-9, lit=1.0, skip=()):
    """A row of arches seen from the front, y being the front face."""
    n = max(1, round((x1-x0)/span)); s = (x1-x0)/n; I = ink
    for i in range(n+1): pier(x0+i*s, y+depth/2, w, depth*1.02, spring, bottom, shade(col, lit))
    for i in range(n):
        if i in skip: continue
        a, b = x0+i*s+w*.42, x0+(i+1)*s-w*.42; c, r = (a+b)/2, (b-a)/2; crown = top-.55; m = 14; J = ink(c, y)
        arc = [(c-r*math.cos(math.pi*k/m), spring+(crown-spring)*math.sin(math.pi*k/m)) for k in range(m+1)]; xs = [x0+i*s]+[p[0] for p in arc]+[x0+(i+1)*s]; zs = [spring-.2]+[p[1] for p in arc]+[spring-.2]
        V = [(x, y, z) for x, z in zip(xs, zs)]+[(x, y, top) for x in xs]+[(x, y+depth, z) for x, z in zip(xs, zs)]; N = len(xs)
        F = [[k, k+1, N+k+1, N+k] for k in range(N-1)]+[[2*N+k, 2*N+k+1, k+1, k] for k in range(N-1)]
        J.mesh(V, F, [shade(col, lit*R.uniform(.84, .94)) for _ in range(N-1)]+[shade(col, .42)]*(N-1), hull=0); remember(V, F[:N-1])
        J.stroke([(x, y-.01, z) for x, z in arc], .03, .006, .1, .2); J.stroke([(x+(x-c)*.16, y-.01, z+.30) for x, z in arc[1:-1]], .016, .008, .1, .2, .1)
        for k in range(1, m): x, z = arc[k]; dx, dz = (x-c)/r, max(.25, (z-spring)/(crown-spring)); q = math.hypot(dx, dz); J.stroke([(x, y-.012, z), (x+dx/q*.3, y-.012, min(top-.05, z+dz/q*.3))], .013, .004, .3)
        for _ in range(4): x = R.uniform(a, b); z = R.uniform(top-.45, top-.15); J.stroke([(x, y-.012, z), (x+R.uniform(.2, .5), y-.012, z+R.uniform(-.03, .03))], .010, .004, .5)
for g, d in bridges.values() if THEME == "stone" else []:
    x0, y0, x1, y1 = g.bounds
    if d == "x": core(g, -.05, -.55, .2, shade(DARK, .7)); arcade(x0+.6, x1-.6, y0+.18, (y1-y0)*.8, -.30, 3.6, -2.0, DARK, .95)
    else:
        core(g, -.05, -.9, .18, shade(DARK, .6)); n = max(1, round((y1-y0)/3.4))
        for i in range(n): pier((x0+x1)/2, y0+(i+.5)*(y1-y0)/n, (x1-x0)*.86, 1.3, -.75)
        for a, b in along(LineString([(x0, y0), (x0, y1)]), 1.3): block(x0+.42, (a[1]+b[1])/2, -1.25, (.7, abs(b[1]-a[1]), .85), shade(DARK, .8), chops=3, tilt=.05, hatch=1)
        for a, b in along(LineString([(x1, y0), (x1, y1)]), 1.3): block(x1-.42, (a[1]+b[1])/2, -1.25, (.7, abs(b[1]-a[1]), .85), shade(DARK, .8), chops=3, tilt=.05, hatch=1)
# the piece that falls, in slabs of its own
if fall:
    x0, y0, x1, y1 = fall.bounds; n = 4
    for i in range(n):
        for j in range(2):
            cx, cy = x0+(j+.5)*(x1-x0)/2, y0+(i+.5)*(y1-y0)/n; F_ = Ink(900+i*2+j); F_.chunk((0, 0, -.62), ((x1-x0)/2*.99, (y1-y0)/n*1.0, .635), shade(FLOOR, R.uniform(.92, 1.02)), 950+i*2+j, chops=2, chop=.07, tilt=.012, hatch=2, ink=.02); F_.build(f"Fall{i}{j}", None, (cx, cy, 0))
for u in getattr(P, "RUINS", []):
    arcade(u["x"][0], u["x"][1], -u["z"], 1.2, u["top"], u["span"], .4, STONE, 1.15, -9, .86, (1,))
    n = max(1, round((u["x"][1]-u["x"][0])/u["span"])); s = (u["x"][1]-u["x"][0])/n
    for i in range(n+1):
        for k in range(R.randint(1, 3)): block(u["x"][0]+i*s+R.uniform(-.1, .1), -u["z"]+.6, .4+k*.85, (1.15, 1.2, .86), shade(STONE, .84), chops=4, chop=.2, tilt=.04, hatch=1)
    for i in range(n):
        if i != 1:
            for k in range(4): block(u["x"][0]+(i+(k+.5)/4)*s, -u["z"]+.6, u["top"]-.04, (s/4*.98, 1.35, R.uniform(.28, .5)), shade(STONE, .95), chops=3, chop=.2, tilt=.03, hatch=1)

# ---------------------------------------------------------------- things that stand on it
def pillar(x, y, h, w):
    block(x, y, 0, (w*1.3, w*1.2, .36), coll=True, chops=3, chop=.12, tilt=.03); n = max(1, round(h/.75)); hh = h/n
    for k in range(n): block(x+R.uniform(-.03, .03), y, .34+k*hh, (w*R.uniform(.94, 1.02), w*.95, hh), shade(STONE, R.uniform(.94, 1.04)), chops=2 if k < n-1 or h > 1.4 else 6, chop=.1 if k < n-1 or h > 1.4 else .4, tilt=.02)
    if h > 1.4: block(x, y, .34+h, (w*1.22, w*1.22, .38), shade(STONE, 1.05), chops=4, chop=.14, tilt=.03)
for x, z, h, w in P.PILLARS: pillar(x, -z, h, w)
for pts, h in P.WALLS:
    for a, b in zip(pts, pts[1:]):
        L = math.dist(a, b); n = max(1, round(L/.92))
        for i in range(n): u = (i+.5)/n; block(a[0]+(b[0]-a[0])*u, -(a[1]+(b[1]-a[1])*u), 0, (L/n*.98, .5*R.uniform(.9, 1.1), h*R.uniform(.75, 1.15)), coll=True, chops=3, chop=.12, tilt=.03, yaw=-math.atan2(b[1]-a[1], b[0]-a[0])+R.uniform(-.04, .04))
for x, z, w, d, h in getattr(P, "ROCKS", []): block(x, -z, 0, (w, d, h), shade(DARK, R.uniform(.82, 1.0)), coll=True, chops=7, chop=.42, tilt=.16, yaw=R.uniform(-.5, .5), taper=.12, hatch=2)
def tree(x, y, h, r0, seed, depth=3):
    if not mine(x, y) and PART != "data": return
    T = ink(x, y, "Tree"); r = random.Random(seed); bark, black = hexc("#6a5042"), hexc("#241c18"); b = Vector((x, y, 0)); lean = -.25 if seed % 2 else .28
    def limb(p, d, L, rad, lvl):
        n = 6 if lvl == 0 else 4; pts, rr = [p], [rad*1.6 if lvl == 0 else rad]
        for i in range(n): d = (d+Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.5, .7)))*(.20 if lvl == 0 else .34)).normalized(); pts.append(pts[-1]+d*L/n); rr.append(max(.012, rad*(1-.42*(i+1)/n) if lvl < depth else rad*(1-(i+1)/n)))
        T.tube(pts, rr, black, 7 if lvl < 2 else 5, .022 if lvl < 3 else .012, True, cols=[bark, black, black, bark, black, shade(bark, .7), black] if lvl < 2 else [black, shade(bark, .6), black, black, black])
        if lvl < 2:
            for k in range(4): a = r.uniform(-.9, .9); T.stroke([q+Vector((math.sin(a)*w, -math.cos(a)*w*.8, w*.3)) for q, w in zip(pts, rr)], .014, .02, .6, gap=.15)
        if lvl < depth:
            for k in range(3 if lvl == 0 else 2): t = pts[-1] if k < 2 else pts[r.randint(max(2, n-2), n-1)]; limb(t, (d*.6+Vector((r.uniform(-1.1, 1.1), r.uniform(-.8, .8), r.uniform(-.1, .85)))).normalized(), L*r.uniform(.55, .78), rr[-1]*r.uniform(.68, .9), lvl+1)
    limb(b, Vector((lean, .15, 1)).normalized(), h*.62, r0, 0)
    for k in range(6): a = k*1.05+r.uniform(-.2, .2); d = Vector((math.cos(a), math.sin(a), 0)); T.tube([b+Vector((0, 0, .4))+d*r0*.7, b+d*r0*1.9+Vector((0, 0, .12)), b+d*r0*r.uniform(2.6, 3.4)+Vector((0, 0, -.03))], [r0*.42, r0*.27, .02], black, 5, .02, True, cols=[bark, black, black, black, black])
    colliders.append([(x+math.cos(a)*r0*1.4, y+math.sin(a)*r0*1.4) for a in [k*math.pi/4 for k in range(8)]])
for i, (x, z, h, r0) in enumerate(P.TREES): tree(x, -z, h, r0, 40+i)
if THEME == "field": field.build(sys.modules[__name__])
else: stonework.build(sys.modules[__name__])
rubble = 0
while rubble < (floor.area*.055 if THEME == "stone" else 26):                        # loose stones near the rims
    part = R.choice(parts); p = part.exterior.interpolate(R.uniform(0, part.exterior.length)); x, y = p.x+R.uniform(-.9, .9), p.y+R.uniform(-.9, .9)
    if not floor.buffer(-.35).contains(Point(x, y)) or deck.contains(Point(x, y)): rubble += .2; continue
    s = R.uniform(.14, .36); block(x, y, 0, (s, s*.8, s*.55), shade(STONE, R.uniform(.85, 1)), chops=4, chop=.3, tilt=.1, yaw=R.uniform(0, 3), hatch=0, cracks=0, ivy=False, ink=.016); rubble += 1
# stumps of other piers, far below: they give the drop its depth
stumps = 0; whole = full.union(fall) if fall else full; free_of = unary_union([whole, turn(P.YARD["field"]).buffer(1.5)]) if away else whole
for _ in range(int(P.SIZE[0]*P.SIZE[1]*.2)):
    x, y = R.uniform(-6, P.SIZE[0]+6), -R.uniform(-4, P.SIZE[1]+5); d = free_of.distance(Point(x, y))
    if d < 2.2 or any(math.hypot(x-a, y-b) < 5.4 for a, b in [c[:2] for c in colliders if len(c) == 2]): continue
    colliders.append((x, y)); top = -R.uniform(2.0, 4.6); w = R.uniform(1.2, 2.4)
    if THEME == "field" and stumps % 3 != 2: field.barn(sys.modules[__name__], x, y, w, top, R.uniform(-.6, .6)+(math.pi/2 if R.random() < .4 else 0)); stumps += 1; continue
    pier(x, y, w, w*.9, top, -9.5, shade(DARK if THEME == "stone" else field.EARTH, .8)); stumps += 1
colliders = [c for c in colliders if len(c) > 2]

# ---------------------------------------------------------------- ivy
bvh = BVHTree.FromPolygons(*solid); fv = []; ff = []
view = Vector((0, .68, -.73)); ivy, grid = [], {}
for x, z, sp, n in P.IVY if PART in ("", "data") else []:
    e = min((r for q in parts for r in (q.exterior, *q.interiors)), key=lambda r: r.distance(Point(x, -z))); hang = e.distance(Point(x, -z)) < .45 and -z < e.interpolate(e.project(Point(x, -z))).y+.5 and not any(abs(x-a)+abs(z-b) < 1 for a, b, _, _ in P.PILLARS)
    for _ in range(int(n*3.0)):
        u, v = R.gauss(0, sp*.55), R.gauss(0, .55); q = Vector((x+u, -z+(R.uniform(-.1, .5) if hang else v*.8), (.2-abs(R.gauss(0, 1.15))) if hang else R.uniform(0, 1.9)*max(0, 1-abs(u)/sp)))
        h, nn, _, _ = bvh.ray_cast(q-view*6, view)
        if h is None:
            t = (q-view*6).z/-view.z; h = q-view*6+view*t; nn = Vector((0, 0, 1))
            if not floor.contains(Point(h.x, h.y)): continue
        elif (h-q).length > 1.6: continue
        if h.z < -.02 and h.z < -4: continue
        if h.z < 0 and floor.buffer(-.3).contains(Point(h.x, h.y)): h = Vector((h.x, h.y, 0)); nn = Vector((0, 0, 1))
        if nn.dot(view) > 0: nn = -nn
        nn = (nn-view*.55+Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1)))*.16).normalized(); p = h+nn*R.uniform(.03, .11); s = R.uniform(.19, .31); c = (int(p.x//.4), int(p.y//.4), int(p.z//.4))
        near = [w for i in (-1, 0, 1) for j in (-1, 0, 1) for l in (-1, 0, 1) for w in grid.get((c[0]+i, c[1]+j, c[2]+l), ())]
        if any((p-w[0]).length < .56*(s+w[1])/2*1.1 for w in near): continue
        grid.setdefault(c, []).append((p, s)); ivy.append([round(k, 3) for k in (p.x, p.z, -p.y, nn.x, nn.z, -nn.y, s, R.uniform(-.9, .9), R.random())])

# ---------------------------------------------------------------- out
if PART != "data":
    for (kind, i, j), I in inks.items():
        if not PART or BOX[0] <= (i+.5)*CELL < BOX[2] and BOX[1] <= (j+.5)*CELL < BOX[3]: I.build(f"{kind}_{i}_{j}")
own = [f for f in colliders if not PART or BOX and mine(*np.mean(f, 0))] if PART != "data" else []
for i, f in enumerate(own):
    f = np.array(f); h = f[ConvexHull(f).vertices]; n = len(h); me = bpy.data.meshes.new("c"); me.from_pydata([(x, y, z) for z in (-.5, 3) for x, y in h], [], [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)]+[[n-1-k for k in range(n)], [n+k for k in range(n)]]); bpy.context.collection.objects.link(bpy.data.objects.new(f"Solid{i:03d}-convcolonly", me))
if PART != "data": export(os.path.join(OUT, "models", NAME+("_"+PART if PART else "")+".glb"))
if PART.isdigit(): print("OK", NAME, "part", PART, "tris", sum(len(f)-2 for I in inks.values() for f in I.F), "cells", len(inks), "%.0fs" % (time.time()-T0)); sys.stdout.flush(); os._exit(0)
# how far every point is from the edge: + on stone, - over the drop. The game walks, slides and leaps by this.
Q = 4; w, h = P.SIZE[0]*Q, P.SIZE[1]*Q; X, Y = np.meshgrid((np.arange(w)+.5)/Q, -(np.arange(h)+.5)/Q); pts = shapely.points(X, Y)
_r = [np.asarray(l.coords) for l in getattr(full.boundary, "geoms", [full.boundary])]; _t = shapely.STRtree(shapely.linestrings(np.concatenate([np.stack([c[:-1], c[1:]], 1) for c in _r]))); _n, d = _t.query_nearest(pts.ravel(), return_distance=True, all_matches=False); shapely.prepare(full)          # asked edge by edge: exact, and a matter of seconds
d = d[np.argsort(_n[0], kind="stable")].reshape(h, w)*np.where(shapely.contains(full, pts), 1, -1); enc = np.clip(d*32+128, 0, 255).astype(np.uint8)
json.dump({"size": P.SIZE, "q": Q, "edge": base64.b64encode(enc.tobytes()).decode(), "fall": [round(v, 3) for v in (fall.bounds[0], -fall.bounds[3], fall.bounds[2], -fall.bounds[1])] if fall else [], "mark": P.MARK, "ivy": ivy, "grass": P.GRASS, "perches": P.PERCHES,
    "exits": P.EXITS, "fore": P.FORE, "covers": getattr(P, "COVERS", []), "parts": len(getattr(P, "PARTS", [])), **(field.data(sys.modules[__name__]) if THEME == "field" else {})}, open(os.path.join(OUT, "models", NAME+".json"), "w"))
import prove; prove.check(P, enc.reshape(h, w)/32.0-4.0, Q, [[(x, -y) for x, y in c] for c in colliders])
from PIL import Image, ImageDraw          # the chart, 5 pixels to a unit
k = 3; s = 5*k; im = Image.new("RGBA", (P.SIZE[0]*s, P.SIZE[1]*s)); D = ImageDraw.Draw(im); ox = oy = 0
at = lambda g: [(ox+x*s, oy-y*s) for x, y in g.exterior.coords]; 
for grow, col in ((.95, "#0d0b0a"), (.60, "#d9c08c"), (.14, "#0d0b0a"), (-.10, "#6f6754")):
    g = whole.buffer(grow); mask = Image.new("L", im.size); M = ImageDraw.Draw(mask)
    for q in getattr(g, "geoms", [g]):
        M.polygon(at(q), fill=255)
        for h in q.interiors: M.polygon(at(Polygon(h)), fill=0)
    im.paste(Image.new("RGBA", im.size, col), mask=mask)
im.resize((P.SIZE[0]*5, P.SIZE[1]*5), Image.LANCZOS).save(os.path.join(OUT, "ui", f"map_{NAME}.png"))
print("OK", NAME, "slabs", len(slabs), "ivy", len(ivy), "colliders", len(colliders), "stumps", stumps, "tris", sum(len(f)-2 for I in inks.values() for f in I.F), "cells", len(inks), "%.0fs" % (time.time()-T0))
