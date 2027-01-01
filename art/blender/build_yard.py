"""The ground of the graveyard (art/levels/yard.py) and where every stone on it stands, after the maker's first picture.
python art/blender/build_yard.py [--plan | --paint]  ->  assets/models/yard.glb (ground, joints, rifts), assets/models/yard.json (where the stones, fires and eyes are, and what can be seen but not walked on), assets/yard/floor.png (the ground, painted)
The stones themselves: build_stones.py. Everything here is in x and z of the plan; only what goes into the model is turned to Blender's axes."""
import sys, os, math, random, json, base64, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "../levels")]; T0 = time.time()
import numpy as np, shapely, cv2
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union
from scipy.spatial import Voronoi
from scipy.ndimage import gaussian_filter
import lowlight as P, yard as Y
OUT = os.path.join(HERE, "../../assets"); PX = 16; R = random.Random(17); YD = P.YARD; way, field, rift, rest, deck = (YD[k] for k in ("way", "field", "rift", "rest", "deck")); X0, Z0, x1, z1 = [math.floor(field.bounds[0])-1, math.floor(field.bounds[1])-1, math.ceil(field.bounds[2])+1, math.ceil(field.bounds[3])+1]; W, D = x1-X0, z1-Z0
SIZE = {k: v for k, v in json.load(open(os.path.join(HERE, "stones.json"))).items()}; pieces = Y.pieces; [shapely.prepare(g) for g in (way, field, rift, rest)]
inw = lambda x, z: bool(shapely.contains_xy(way, x, z))
MORE = W*D/(116*137)                                                      # so much more ground there is now than when the numbers below were found
# who lies where: the cheap seats are wood and crooked, the better end is stone, straight and fenced in, and the poor have what was left over
FAVOUR = {"seats": {"wood": 4, "post": 2.2, "cross": 2, "shard": 1.5, "broken": 2.2, "obelisk": .12, "pillar": .1, "celtic": .3, "gothic": .4, "tomb": .2, "chain": .2, "fence": .25, "leancross": 1.8}, "better": {"tomb": 4, "obelisk": 2.4, "pillar": 2.2, "celtic": 2.4, "gothic": 2.6, "round": 1.6, "chain": 3, "fence": 3.4, "spire": 2.4, "wood": 0, "post": .25, "broken": .25, "shard": .25, "leancross": .3, "rubble": .4, "rubbleb": .4, "skulls": .2},
    "poor": {"wood": 7, "post": 3, "shard": 2, "skulls": 5, "rubble": 1.6, "obelisk": .1, "pillar": .1, "celtic": .08, "bigcross": .5, "leancross": 1.8, "tomb": .1, "gothic": .2, "fence": .1, "chain": .1, "tree": 2.4, "spire": .2, "flat": .3}}
CROOKED = {"seats": 1.35, "better": .30, "poor": 1.75}
_parts = [(k, g.bounds) for k, g in Y.PART.items()]
def part(x, z): return next((k for k, (a, b, c, d) in _parts if a <= x < c and b <= z < d), "old")
edge_w, edge_f, edge_r = way.boundary, field.boundary, rift.boundary; [shapely.prepare(g) for g in (edge_w, edge_f, edge_r)]

# ---------------------------------------------------------------- where things stand
put_ = []; grid = {}; urns = []; graves = []; eyes = []; walls = []
def clash(x, z, r):
    for i in range(int((x-3)//3), int((x+3)//3)+1):
        for j in range(int((z-3)//3), int((z+3)//3)+1):
            for a, b, q in grid.get((i, j), ()):
                if math.hypot(a-x, b-z) < r+q: return True
    return False
def reserve(x, z, r): grid.setdefault((int(x//3), int(z//3)), []).append((x, z, r))
RQ = 12; _w = np.zeros((D*RQ, W*RQ), np.uint8)                              # the way as a picture: asked many thousand times
for g_ in pieces(way): m_ = np.zeros_like(_w); cv2.fillPoly(m_, [np.round((np.array(c)-(X0, Z0))*RQ).astype(np.int32) for c in [g_.exterior.coords, *[h.coords for h in g_.interiors]]], 1); _w |= m_
_n = np.where(_w > 0, np.arange(D*RQ)[:, None], -10**6); _n = np.maximum.accumulate(_n, 0)
from scipy import ndimage as _nd
_sd = {}
def far(g, x, z):
    """How far it is from so many points to a piece of ground, and below nought how deep they are in it. Read off a picture of it: to a hand's breadth, and a hundred times as quick as asking the outline."""
    if id(g) not in _sd:
        m = np.zeros(((D+8)*RQ, (W+8)*RQ), np.uint8)
        for p_ in pieces(g): u = np.zeros_like(m); cv2.fillPoly(u, [np.round((np.array(c)-(X0-4, Z0-4))*RQ).astype(np.int32) for c in [p_.exterior.coords, *[h.coords for h in p_.interiors]]], 1); m |= u
        _sd[id(g)] = ((_nd.distance_transform_edt(m == 0)-_nd.distance_transform_edt(m > 0))/RQ).astype(np.float32)
    return cv2.remap(_sd[id(g)], ((np.asarray(x, np.float32)-X0+4)*RQ).reshape(-1, 1), ((np.asarray(z, np.float32)-Z0+4)*RQ).reshape(-1, 1), cv2.INTER_LINEAR).reshape(np.shape(x)) if np.size(x) < 30000 else _nd.map_coordinates(_sd[id(g)], [(np.asarray(z)-Z0+4)*RQ, (np.asarray(x)-X0+4)*RQ], order=1, mode="nearest")
def north(x, z):
    """How far it is from here to open ground behind this spot, seen from the camera: what stands here must not hide it."""
    j, i = int((z-Z0)*RQ)-2, int((x-X0)*RQ)
    if not (0 <= j < D*RQ and 0 <= i < W*RQ): return 99.0
    t = (j+2-_n[j, i])/RQ; return t if t < 6.3 else 99.0
def tallest(x, z): return (north(x, z)+.75)/1.25
def put(kind, x, z, yaw=None, lean=None, tilt=0.0, s=1.0, tight=.80, force=False, r=None):
    hw, hd, h = SIZE[kind]; r = r if r is not None else (.62*max(hw, hd)+.38*min(hw, hd))*s*tight
    if not force:
        p = Point(x, z)
        if not field.contains(p) or way.contains(p) or edge_f.distance(p) < min(.5, hd*s) or edge_w.distance(p) < hd*s*.80 or h*s > tallest(x, z)+.02 or clash(x, z, r): return False
    cr = CROOKED.get(part(x, z), 1); yaw = R.uniform(-.34, .34)*cr if yaw is None else yaw; lean = R.gauss(0, .15 if kind in ("post", "tall", "shard", "wood") else .10)*cr if lean is None else lean; reserve(x, z, r); put_.append([kind, x, z, yaw, lean, tilt, s]); return True
STANDS = ["round", "low", "gothic", "shoulder", "square", "broken", "two", "post", "shard", "tall", "cross", "ring", "wood", "spire"]; LOWS = ["low", "broken", "rubble", "rubbleb", "flat", "wallb", "wall", "skulls", "round", "tomb"]
def pick(cap, among, weights, x, z): f = FAVOUR.get(part(x, z), {}); q = [(k, w*f.get(k, 1)) for k, w in zip(among, weights) if SIZE[k][2] <= cap and w*f.get(k, 1) > 0]; return R.choices([k for k, _ in q], [w for _, w in q])[0] if q else None
def fire(kind, x, z, s=1.0, force=False):
    if not put(kind, x, z, R.uniform(-.2, .2), R.gauss(0, .02), 0, s, 1.0, force): return False
    urns.append([x, z, (SIZE[kind][2]-.06)*s, s*R.uniform(.92, 1.12)]); return True
for x, z, r in [(*l["at"], .7) for l in P.LAMPS if Y.ZONE.contains(Point(l["at"]))]+[(P.GATE["at"][0]+dx, P.GATE["at"][1]+dz, 1.1) for dx in (-1.6, 0, 1.6) for dz in (-1.4, -.2)]+[(266.4+dx, z, 1.3) for dx in (-6, -4, -2, 0, 2, 4, 6) for z in (125.8, 127.6)]: reserve(x, z, r)
# the ones that make the picture: where you come out, at every turn of the way, and at the bridge
BY_HAND = [("obelisk", 246.0, 79.0, -.10, .02, 1.0), ("pillar", 234.2, 82.2, .16, 0, 1.0), ("obelisk", 227.0, 80.2, .14, -.03, .95), ("bigcross", 212.8, 84.6, -.12, .05, .96), ("pillar", 200.4, 84.2, .10, 0, 1.0),
    ("leancross", 206.4, 83.0, .16, 0, .92), ("celtic", 194.6, 84.4, .14, 0, 1.0), ("obelisk", 224.6, 54.0, -.10, .02, .9), ("leancross", 212.2, 52.0, .12, 0, .95), ("bigcross", 194.6, 42.0, .20, .04, .9), ("celtic", 200.0, 30.6, -.1, 0, 1.0), ("obelisk", 190.2, 27.6, .10, -.02, .95), ("bigcross", 214.0, 28.6, -.12, -.04, 1.0), ("pillar", 226.4, 28.2, .12, 0, 1.0), ("leancross", 234.6, 32.4, -.14, 0, .95), ("bigcross", 245.6, 33.0, .10, .05, .95), ("obelisk", 173.6, 34.6, -.1, 0, .9),
    # the cheap seats
    ("leancross", 346.8, 140.6, .14, 0, 1.0), ("tree", 358.6, 141.2, -.2, 0, .95), ("leancross", 332.4, 141.6, -.16, 0, .95), ("bigcross", 308.8, 130.4, .14, .07, .95), ("leancross", 323.8, 129.2, -.14, 0, 1.0), ("bigcross", 294.0, 143.0, .12, -.06, .92), ("leancross", 277.4, 143.4, .2, 0, .9), ("tree", 302.0, 144.0, .3, 0, .85),
    # the better end
    ("obelisk", 314.6, 90.8, 0, 0, 1.0), ("obelisk", 329.0, 91.4, 0, 0, 1.0), ("celtic", 332.6, 97.2, -.1, 0, 1.0), ("pillar", 309.6, 96.0, .06, 0, 1.0), ("bigcross", 303.6, 94.8, 0, 0, 1.0), ("obelisk", 287.6, 97.0, .05, 0, .95), ("celtic", 281.6, 98.2, .1, 0, 1.0), ("bigcross", 285.4, 74.4, .06, 0, 1.0), ("celtic", 298.2, 74.6, -.08, 0, 1.0), ("obelisk", 315.4, 70.6, 0, 0, 1.0), ("bigcross", 329.0, 70.6, 0, 0, 1.0), ("pillar", 336.4, 77.8, 0, 0, 1.0), ("obelisk", 344.2, 73.6, 0, 0, .95), ("bigcross", 349.6, 73.0, 0, 0, 1.0), ("obelisk", 356.0, 74.6, 0, 0, .95), ("celtic", 340.0, 100.0, 0, 0, 1.0),
    # the poor
    ("leancross", 213.6, 131.8, .2, 0, .95), ("tree", 230.4, 130.4, .2, 0, .95), ("leancross", 246.4, 132.4, -.2, 0, .9), ("tree", 194.4, 129.4, -.3, 0, .9), ("leancross", 206.0, 134.0, -.2, 0, .9), ("tree", 236.4, 143.6, .1, 0, .85), ("leancross", 217.4, 157.6, .15, 0, .9), ("leancross", 192.4, 151.6, .2, 0, .95), ("tree", 213.8, 144.8, 0, 0, .85)]
wide, deep = way.buffer(.75), field.buffer(-.9); shapely.prepare(wide); shapely.prepare(deep)
for c in P.COVERS:                                                       # the leaves over a hiding place hang on something: a trunk in front of it, among the graves
    if Y.ZONE.contains(Point(c["zone"][:2])):
        q = min((Point(c["zone"][0]+dx*.3, z*.25) for dx in range(-9, 10) for z in range(int(4*(c["zone"][1]+3)), int(4*(c["zone"][1]+10)))), key=lambda p: 99 if wide.contains(p) or not deep.contains(p) else abs(p.x-c["zone"][0]-.6)+abs(p.y-c["zone"][1]-8.6))
        put("trunk", q.x, q.y, .2, 0, 0, 1.0, 1.0, True, 1.0); print("trunk", round(q.x, 1), round(q.y, 1))
for k, x, z, yaw, lean, s in BY_HAND:
    best = None
    for q in range(90):                                                  # near where it was meant: on earth, not on the way
        a, d = q*2.4, .055*q; u, v = x+math.cos(a)*d, z+math.sin(a)*d; hw, hd, h = SIZE[k]
        if field.contains(Point(u, v)) and edge_w.distance(Point(u, v)) > hd*s+.12 and not inw(u, v) and edge_f.distance(Point(u, v)) > .8 and h*s <= tallest(u, v) and not clash(u, v, hw*s*.9): best = (u, v); break
    if best: put(k, *best, yaw, lean, 0, s, 1.0, True, SIZE[k][0]*s*.9)
    else: print("no room for", k, x, z)
for k, x, z in (("chapel", 266.4, 127.4), ("gate", P.GATE["at"][0], P.GATE["at"][1])): put(k, x, z, 0, 0, 0, 1.0, 1.0, True, SIZE[k][0]*.8)          # the two that everything else has to make room for
reads = []
def border(step=1.0):
    """Along the way: points just beside it, and which way the way lies."""
    for g in pieces(way):
        for ring in (g.exterior, *g.interiors):
            n = int(ring.length/step)
            for i in range(n):
                a, b = ring.interpolate(i*step), ring.interpolate(i*step+.4); t = np.array([b.x-a.x, b.y-a.y]); l = np.linalg.norm(t)
                if l < 1e-6: continue
                m = np.array([-t[1], t[0]])/l
                for s in (1, -1):
                    if rest.contains(Point(a.x+m[0]*.4*s, a.y+m[1]*.4*s)): yield a.x, a.y, m*s; break
B = list(border(.5)); gap_ = [Point(g.interpolate(.5, normalized=True)) for g in YD["gaps"]]; near_gap = lambda x, z: any(g.distance(Point(x, z)) < 3.4 for g in gap_)
for q in P.READS:                                                        # what can be read stands with its face to the way, and a candle on it
    best = None
    for x, z, m in B:
        l = math.dist((x, z), q["at"])
        if l > 8.5 or m[1] > -.45: continue
        for o in (.62, .85, 1.15):
            u, v = x+m[0]*.3, z-o
            if field.contains(Point(u, v)) and edge_f.distance(Point(u, v)) > .55 and not inw(u, v) and edge_w.distance(Point(u, v)) > .40 and not clash(u, v, .95) and 2.05 <= tallest(u, v)+.6 and (best is None or l+o < best[0]): best = (l+o, u, v)
    if best: put("read", *best[1:], R.uniform(-.08, .08), R.uniform(-.03, .03), 0, 1.0, 1.0, True, .95); urns.append([best[1]+.10, best[2], 1.92, .40]); reads.append([round(best[1], 2), round(best[2], 2), q["id"], q["says"]])
    else: print("no room to read", q["id"])
last = []                                                                # fires: beside the way, a good walk apart
for x, z, m in sorted(B, key=lambda q: R.random()):
    if any(math.hypot(x-a, z-b) < {"poor": 8.6, "better": 5.8}.get(part(x, z), 6.6) for a, b in last) or near_gap(x, z): continue
    u, v = x+m[0]*.95, z+m[1]*.95; k = "highurn" if m[1] < -.2 and R.random() < .42 else "urn"
    if fire(k, u, v, R.uniform(.92, 1.08)): last.append((x, z))
last = []
for x, z, m in sorted(B, key=lambda q: R.random()):                      # open graves
    if any(math.hypot(x-a, z-b) < {"poor": 4.6, "better": 17}.get(part(x, z), 10) for a, b in last): continue
    d = R.uniform(1.25, 2.0); u, v = x+m[0]*d, z+m[1]*d*.9
    if put("open", u, v, (yw := R.uniform(-.35, .35)), 0, 0, (s := R.uniform(.95, 1.15)), 1.0): last.append((x, z)); graves.append((u, v, yw, s))
for path, h in P.TOMB:                                                   # somebody walled this one up
    for a, b in zip(path, path[1:]):
        l = math.dist(a, b); n = max(1, round(l/2.55)); yaw = -math.atan2(b[1]-a[1], b[0]-a[0]); walls.append([*a, *b])
        for i in range(n): u = (i+.5)/n; put("wall" if h > 1 else "wallb", a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u, yaw, 0, 0, l/n/2.62, 1.0, True, .9)
for i in range(1, len(B)):                                               # little walls at the front of a court, in a row
    x, z, m = B[i]
    if m[1] < .86 or R.random() > .10 or near_gap(x, z): continue
    for k in range(R.randint(2, 3)):
        if not put("wallb" if k else "wall", x+k*2.35*R.uniform(.97, 1.03), z+.62+R.uniform(-.06, .06), R.uniform(-.07, .07), 0, 0, .94, .62): break
for x, z, m in B:                                                        # the first row: it says where the way ends
    d = R.uniform(.42, .95); u, v = x+m[0]*d, z+m[1]*d; cap = tallest(u, v)
    if near_gap(x, z): cap = min(cap, 1.0)
    k = pick(cap, STANDS+LOWS, [3, 3, 2, 3, 3, 2, 2, 3, 2, 1, 3, 1, 1, 1]+[2, 2, 3, 2, 1, .3, .3, .7, 2, .5], x, z)
    if k: put(k, u, v, tight=.70)
for n, among, wts, lo, hi, tight in ((1500, ["bigcross", "leancross", "obelisk", "pillar", "celtic", "spire"], [3, 2.4, 2.6, 1.6, 1.4, 1], .85, 3.4, 1.55), (520, ["bigcross", "leancross", "obelisk", "pillar", "celtic", "tomb", "tree", "chain"], [3.4, 2, 2.8, 2, 1.6, 1.2, .5, 1.2], 3, 16, 1.7), (900, ["flat", "tomb", "chain", "fence", "spire", "ring", "highurn"], [3, 1.4, 1.5, 1.2, 2, 2, .0], .9, 12, 1.2), (5200, STANDS, [2, 1.4, 2, 2.4, 3.4, 1.8, 2, 5, 4, 4.4, 4, 2.4, 2, 2.4], .5, 99, .86)):
    n = int(n*MORE); pts = np.c_[[R.uniform(X0, x1) for _ in range(n)], [R.uniform(Z0, z1) for _ in range(n)]]; pts = pts[shapely.contains_xy(field, pts)]; dw = far(way, pts[:, 0], pts[:, 1]); pts, dw = pts[dw < 19], dw[dw < 19]
    for (x, z), d in zip(pts, dw):
        if d < lo or d > hi or d > 8 and R.random() < .55 and among is STANDS: continue
        k = pick(tallest(x, z), among, wts, x, z)
        if k: put(k, x, z, tight=tight*(1+.05*max(0, d-5)), s=R.uniform(.92, 1.14))
SMALL = ["rubble", "rubbleb", "skulls", "thorn"]
def strewn(n, lo, hi):
    """Places on the earth, so far from the way."""
    q = np.random.default_rng(int(n+hi*100)).uniform((X0, Z0), (x1, z1), (int(n*MORE), 2)); d = far(way, q[:, 0], q[:, 1]); k = (d > lo) & (d < hi) & (far(field, q[:, 0], q[:, 1]) < 0); return [(float(a), float(b), float(c)) for (a, b), c in zip(q[k], d[k])]
for x, z, d in strewn(2600, .3, 7):
    if 1: put(pick(9, SMALL, [5, 3, .8, 1.6], x, z), x, z, R.uniform(-1.2, 1.2), 0, 0, R.uniform(.75, 1.2), .72)
tufts = 0
for x, z, d in strewn(9000, .02, 7):                                     # and grass wherever nothing else is
    if edge_f.distance(Point(x, z)) > .2 and R.random() < math.exp(-d/2.6)*1.2 and not clash(x, z, .16): put_.append([R.choice(("tuft", "tuftb")), x, z, R.uniform(-.5, .5), 0, 0, R.uniform(.7, 1.25)]); reserve(x, z, .12); tufts += 1
mists = []
for x, z, d in strewn(4000, 1.6, 15):                                    # and between them the mist lies
    if all(math.hypot(x-a, (z-b)*1.6) > 6.2 for a, b in mists) and north(x, z) > 3.6: mists.append((x, z))
for x, z, d in strewn(900, 2.6, 8):                                      # somebody looks at you out of the dark
    if all(math.hypot(x-a, z-b) > 7.5 for a, b, *_ in eyes): eyes.append([round(x, 2), round(z, 2), round(R.uniform(.35, .75), 2)])
# what light falls on each: the nearest fire, and the red of the nearest rift
RW = random.Random(404); watch = []; hands = []                             # who stands out there in the fog, and who has not quite got out
cx = np.array([[RW.uniform(X0, x1), RW.uniform(Z0, z1)] for _ in range(int(9000*MORE))]); cp = shapely.points(cx); cd = far(way, cx[:, 0], cx[:, 1]); inside = field.buffer(-1.5); ok = shapely.contains(inside, cp) & (far(rift, cx[:, 0], cx[:, 1]) > 1.6) & (cd > .7) & (cd < 9)
for (x, z), d in zip(cx[ok], cd[ok]):
    x, z, d = float(x), float(z), float(d)
    if len(watch) < 72 and d > 4.2 and all(math.hypot(x-a, z-b) > 11 for a, b, *_ in watch) and north(x, z) > 3.0: watch.append([round(x, 2), round(z, 2), round(RW.uniform(.92, 1.22), 2), round(RW.random(), 3)])
    elif len(hands) < 118 and d < 3.4 and all(math.hypot(x-a, z-b) > 4.2 for a, b, *_ in hands) and all(math.hypot(x-u[0], z-u[1]) > 1.6 for u in urns) and all(math.hypot(x-p[1], z-p[2]) > .8 for p in put_ if not p[0].startswith("tuft")): hands.append([round(x, 2), round(z, 2), round(RW.uniform(.85, 1.15), 2), round(RW.random(), 3)])
print("watchers", len(watch), "hands", len(hands)); U = np.array(urns); red_lines = []; out = {}
def light_on(x, z):
    d = np.hypot(U[:, 0]-x, U[:, 1]-z); d[d < .12] = 99; w = np.exp(-(d/2.1)**2)*1.25+.34*np.exp(-(d/4.2)**2); i = int(np.argmax(w)); s = min(1.35, float(w.sum())); a = math.atan2(U[i, 1]-z, U[i, 0]-x)/math.tau % 1
    p = Point(x, z); q = rift.boundary.interpolate(rift.boundary.project(p)) if not rift.is_empty else p; e = q.distance(p); r = 1.15*math.exp(-(e/2.4)**2)+.18*math.exp(-e/3.4); b = math.atan2(q.y-z, q.x-x)/math.tau % 1; return s, a, r, b
for k, x, z, yaw, lean, tilt, s in put_:
    c, a, r, b = light_on(x, z); g = R.choice((R.uniform(.62, .80), R.uniform(.78, 1.0), R.uniform(.92, 1.10))); out.setdefault(k, []).append([round(v, 3) for v in (x, z, yaw, lean, tilt, s, g*R.uniform(.93, .99), g*R.uniform(.88, .92), g*R.uniform(.84, .90), c, a, r, b)])
print("way %.0f field %.0f rift %.0f, picture %d x %d; stones %d (big %d, grass %d) fires %d open graves %d eyes %d  %.0fs" % (way.area, field.area, rift.area, W*PX, D*PX, len(put_), sum(k in ("bigcross", "leancross", "obelisk", "pillar", "celtic") for k, *_ in put_), tufts, len(urns), len(graves), len(eyes), time.time()-T0))
if "--plan" in sys.argv:
    from PIL import Image, ImageDraw
    S = 11; im = Image.new("RGB", (W*S, D*S), (60, 40, 80)); at = lambda c: [((x-X0)*S, (z-Z0)*S) for x, z in c]
    for g, c in ((rift, (190, 30, 60)), (field, (70, 45, 48)), (way, (150, 130, 105))):
        for p in pieces(g): m = Image.new("L", im.size); M = ImageDraw.Draw(m); M.polygon(at(p.exterior.coords), fill=255); [M.polygon(at(h.coords), fill=0) for h in p.interiors]; im.paste(Image.new("RGB", im.size, c), mask=m)
    d_ = ImageDraw.Draw(im)
    for k, x, z, yaw, lean, tilt, s in put_: hw, hd, h = SIZE[k]; c = (90, 220, 255) if "urn" in k else (240, 220, 90) if h > 2.6 else (170, 170, 185) if h > .9 else (120, 60, 66) if "tuft" in k else (120, 110, 120); d_.rectangle([(x-X0-hw*s)*S, (z-Z0-hd*s)*S, (x-X0+hw*s)*S, (z-Z0+hd*s)*S], outline=c)
    im.save(sys.argv[sys.argv.index("--plan")+1]); sys.exit()

# ---------------------------------------------------------------- the broad stones of the way
import inkkit, hellkit; from hellkit import *
inkkit.CAM = Vector(VIEW); inkkit.reset(); inkkit.STEP[0] = .26; hx = lambda h: np.array(hexc(h)); hellkit.R.seed(23); CELL = 14.0; inks = {}; rng = np.random.default_rng(12)
def ink(x, z, kind="Ground"):
    k = (kind, int((x-X0)//CELL), int((z-Z0)//CELL))
    if k not in inks: inks[k] = Stone(len(inks)+1)
    return inks[k]
at_ = lambda x, z, y=.0: (x-X0, -(z-Z0), y)                              # the plan -> Blender, from the corner of the picture
q = np.c_[rng.uniform(X0, x1, int(90000*MORE)), rng.uniform(Z0, z1, int(90000*MORE))]; q = q[shapely.contains_xy(way.buffer(1.5), q)]; d = -far(way, q[:, 0], q[:, 1]); r_ = np.interp(d, [-1.5, 0, 1.2, 2.8], [.72, .76, 1.12, 1.62]); S, SR = [], []; cells = {}
for p, r in zip(q, r_):
    c = (int(p[0]//3), int(p[1]//3))
    if any(math.hypot(p[0]-a, p[1]-b) < (r+e)*.5 for i in (-1, 0, 1) for j in (-1, 0, 1) for a, b, e in cells.get((c[0]+i, c[1]+j), ())): continue
    cells.setdefault(c, []).append((p[0], p[1], r)); S.append(p); SR.append(r)
V_ = Voronoi(np.array(S+[(-200, -500), (800, -500), (-200, 800), (800, 800)])); VX = V_.vertices.copy(); to = np.arange(len(VX))
def root_(i):
    while to[i] != i: i = to[i]
    return i
for a, b in V_.ridge_vertices:
    if a < 0 or b < 0: continue
    a, b = root_(a), root_(b)
    if a != b and math.dist(VX[a], VX[b]) < .26: VX[a] = (VX[a]+VX[b])/2; to[b] = a
wob = Y.wave(3); bare = lambda x, z: math.sin(x*.31+1.3)*math.sin(z*.37+.4)+.6*math.sin(x*.83+z*.61) > .84          # here the earth has the way back
plates = []; edge = {}; GX, GZ = P.GRAVE["at"]          # yours: bare earth all round it
for i in range(len(S)):
    r = V_.regions[V_.point_region[i]]
    if not r or -1 in r: continue
    v = []; [v.append(root_(k)) for k in r if not v or root_(k) != v[-1]]; v = v[:-1] if len(v) > 1 and v[0] == v[-1] else v
    if len(v) < 3 or Polygon(VX[v]).area > 14: continue
    c = Polygon(VX[v]).centroid; de = edge_w.distance(c)*(1 if way.contains(c) else -1); on = de > -.35 and not (abs(c.x-GX) < 2.1 and -3.0 < c.y-GZ < 2.9) and (de > .9 or R.random() < .62) and not (bare(c.x, c.y) and R.random() < .8) or deck.contains(c)
    if on: plates.append((v, c, de)); [edge.setdefault((min(a, b), max(a, b)), []).append(len(plates)-1) for a, b in zip(v, v[1:]+v[:1])]
one = list(range(len(plates))); big_ = [1]*len(plates)
def whose(i):
    while one[i] != i: i = one[i]
    return i
none = set()
for k in R.sample(sorted(edge), len(edge)):                              # some are one stone, whatever the net says: else it would look like a honeycomb
    if len(edge[k]) < 2: continue
    a, b = whose(edge[k][0]), whose(edge[k][1]); near_ = edge_w.distance(Point((VX[k[0]]+VX[k[1]])/2)) < .8
    if a == b: none.add(k)
    elif not near_ and big_[a]+big_[b] <= 3 and R.random() < .42: one[b] = a; big_[a] += big_[b]; none.add(k)
none = {k for k in edge if len(edge[k]) == 2 and whose(edge[k][0]) == whose(edge[k][1])}
lines = {}
for (a, b) in edge:
    p, q = VX[a], VX[b]; l = math.dist(p, q); n = max(1, int(l/.55)); t = (q-p)/max(l, 1e-6); s = np.array([-t[1], t[0]]); lines[(a, b)] = [p]+[p+(q-p)*(j+R.uniform(-.2, .2))/n+s*R.uniform(-1, 1)*min(.11, .07*l) for j in range(1, n)]+[q]
nxt = {}
for a, b in edge: nxt.setdefault(a, []).append(b); nxt.setdefault(b, []).append(a)
veins = set(); keys = sorted(edge)
def vein(k, n):
    """Red light runs along the joints for a while."""
    a, b = k
    for _ in range(n):
        veins.add((min(a, b), max(a, b))); m = [c for c in nxt[b] if c != a]
        if not m: break
        a, b = b, m[int(np.argmax([(VX[c]-VX[b])@(VX[b]-VX[a])+R.random()*.8 for c in m]))]
        if R.random() < .22 and len(m) > 1: veins.add((min(a, m[0]), max(a, m[0])))
far_ = lambda k: rift.distance(Point((VX[k[0]]+VX[k[1]])/2))
for k in keys:
    e = far_(k)
    if e < 1.8 and R.random() < .05: vein(k, R.randint(2, 4))
starts = []
for k in R.sample(keys, len(keys)):
    m = (VX[k[0]]+VX[k[1]])/2
    if len(edge[k]) == 2 and all(math.hypot(*(m-s)) > 10.5 for s in starts): starts.append(m); vein(k, R.randint(2, 4))
veins = {k for k in veins if k in edge and k not in none and all(way.contains(Point(VX[i])) and not deck.buffer(.6).contains(Point(VX[i])) for i in k)}
gap = {}
for k in edge: e = edge_w.distance(Point((VX[k[0]]+VX[k[1]])/2)); gap[k] = R.uniform(.055, .10) if k in veins else R.uniform(.04, .10) if e < 1.3 else R.choice((R.uniform(.010, .024), R.uniform(.018, .050)))
def wide(k, w): l = lines[k]; g = LineString(l); return g.buffer(w, 4, cap_style="round")
slabs = []
groups = {}; firm_ = field.buffer(-.10)
for i, (v, c, de) in enumerate(plates):
    ks = [(min(a, b), max(a, b)) for a, b in zip(v, v[1:]+v[:1])]; ring = [tuple(p) for (a, b), k in zip(zip(v, v[1:]+v[:1]), ks) for p in (lines[k] if a < b else lines[k][::-1])[:-1]]; g = Polygon(ring); g = g if g.is_valid else g.buffer(0); q = groups.setdefault(whose(i), [[], [], de]); q[0].append(g.buffer(.004)); q[1] += [k for k in ks if k not in none]
for q in groups.values():
    g = unary_union(q[0]).difference(unary_union([wide(k, gap[k]) for k in q[1]])).intersection(firm_); g = max(pieces(g) or [Polygon()], key=lambda h: h.area); c, de = g.centroid, q[2]
    if g.area > .10: slabs.append((Polygon(g.exterior).simplify(.02), c, de))
    if g.area > 1.0 and R.random() < .24:                                # one has broken in two
        x, z = c.x, c.y; a = R.uniform(0, math.pi); p, q = np.array([x-math.cos(a)*2, z-math.sin(a)*2]), np.array([x+math.cos(a)*2, z+math.sin(a)*2]); l = LineString([p]+[p+(q-p)*u+np.array([R.uniform(-.14, .14), R.uniform(-.14, .14)]) for u in (.2, .35, .5, .65, .8)]+[q]).intersection(g.buffer(-.02))
        for w in getattr(l, "geoms", [l]):
            if w.geom_type == "LineString" and w.length > .4: ink(x, z).stroke([at_(a, b, .012) for a, b in w.coords], R.uniform(.013, .024), .012, .3, gap=.02)
for g, c, de in slabs:                                                   # their outlines, by the pen, and the light on the upper edge
    I = ink(c.x, c.y); q = list(shapely.geometry.polygon.orient(g).exterior.coords)[:-1]; n = len(q); L = 0; run = []
    I.stroke([at_(x, z, .011) for x, z in q+[q[0]]], R.uniform(.011, .019), .006, .04)
    for j in range(n):                                                   # a chipped edge on the side towards the light
        a, b = np.array(q[j]), np.array(q[(j+1) % n]); t = b-a; l = np.linalg.norm(t)
        if l < .14: continue
        m = np.array([t[1], -t[0]])/l; m = m if not g.contains(Point((a+b)/2+m*.05)) else -m
        if m@np.array([-.55, -.83]) > .35 and R.random() < .60: k = R.uniform(1.25, 1.7); I.stroke([at_(*(a+t*u-m*.045), .013) for u in (R.uniform(.02, .2), .5, R.uniform(.75, .98))], R.uniform(.011, .022), .006, .35, gap=.1, color=tuple(np.clip(np.array([.44, .375, .32])*k, 0, 1)))
    for _ in range(R.choice((0, 0, 1, 1, 2))):
        x, z = c.x+R.uniform(-.5, .5), c.y+R.uniform(-.4, .4)
        if not g.buffer(-.12).contains(Point(x, z)): continue
        k = R.random()
        if k < .5: a = math.radians(R.uniform(-14, 30)); l = R.uniform(.12, .42); I.stroke([at_(x-math.cos(a)*l/2, z+math.sin(a)*l/2, .012), at_(x, z+.01, .012), at_(x+math.cos(a)*l/2, z-math.sin(a)*l/2, .012)], .011, .006, .5)
        else: [I.stroke([at_(x+j*.08, z, .012), at_(x+j*.08+.10, z-.13, .012)], .008, .004, .5) for j in range(R.randint(2, 4))]
for k in veins:                                                          # what glows between them
    l = lines[k]; m = np.mean(l, 0); I = ink(*m, "Vein"); I.stroke([at_(x, z, .014) for x, z in l], gap[k]*1.02, .010, .16, color=hexc("#8e1428")); I.stroke([at_(x, z, .020) for x, z in l], gap[k]*.46, .012, .30, color=hexc("#ff4a48"))

# ---------------------------------------------------------------- the ground itself, in one piece, with holes where the graves are open
holes = []
for x, z, yw, s in graves: w, l = .93*s, .57*s; c_, s_ = math.cos(yw), math.sin(yw); holes.append(Polygon([(x+a*w*c_+b*l*s_, z-a*w*s_+b*l*c_) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]))
holes.append(box(GX-.74, GZ-1.36, GX+.74, GZ+1.36)); ground = field.difference(unary_union(holes)); G = 2.6; shapely.prepare(ground)
for i in range(int(W/G)+1):
    for j in range(int(D/G)+1):
        g = ground.intersection(box(X0+i*G, Z0+j*G, X0+(i+1)*G, Z0+(j+1)*G))
        for p in pieces(g):
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(p.simplify(.03))): c = list(shapely.geometry.polygon.orient(t).exterior.coords)[:-1]; ink(X0+(i+.5)*G, Z0+(j+.5)*G, "Floor").lay([at_(x, z) for x, z in c], [[2, 1, 0]], np.full((3, 3), .5), "paved")
# the rifts: broken earth, darker and then red, and what burns at the bottom
def cliff(ring, hot):
    """Down from this edge, in splinters. hot: there is red light under it."""
    q = LineString(shapely.geometry.polygon.orient(Polygon(ring)).exterior.coords); n = int(q.length/.62); P_ = np.array([q.interpolate((i+R.uniform(-.25, .25))*q.length/n).coords[0] for i in range(n)]); cols = [hx(c) for c in (("#34232b", "#281922", "#32141f", "#661628", "#b32c44") if hot else ("#33232c", "#281c26", "#2a1f2e", "#33273c", "#40324c"))]; ys = (0, -.42, -1.05, -1.70, -2.45) if hot else (0, -.5, -1.3, -2.4, -3.8)
    N = np.array([(lambda t: np.array([t[1], -t[0]])/max(1e-6, np.linalg.norm(t)))(P_[(i+1) % n]-P_[i-1]) for i in range(n)]); K = np.array([[R.uniform(-.05, .05), R.uniform(-.16, .10), R.uniform(-.22, .10), R.uniform(-.3, .06)] for _ in range(n)]); J = [[y+(R.uniform(-.16, .16) if y else 0) for y in ys] for _ in range(n)]
    return P_, N, K, J, cols
for g in pieces(field):
    for ring in (g.exterior, *g.interiors):
        P_, N, K, J, cols = cliff(ring, True); out_ = 1 if ring is g.exterior else -1; n = len(P_)
        for i in range(n):
            k = (i+1) % n; m = (P_[i]+P_[k])/2; hot = rift.distance(Point(m)) < .7; nn = (N[i]+N[k])*out_
            if nn[1] < -.7: continue                                     # seen from behind
            C = cols if hot else [hx(c) for c in ("#2e2029", "#271c26", "#2c2130", "#372a41", "#453650")]; tone = R.uniform(.82, 1.16); I = ink(*m, "Cliff"); V = []; Q_ = []
            for a in (i, k):
                for h in range(5): o = N[a]*out_*(0 if h == 0 else K[a][h-1]-.10*h); V.append(at_(P_[a][0]+o[0], P_[a][1]+o[1], J[a][h])); Q_.append(np.clip(C[h]*tone*(1.12 if (i % 2) else .9), 0, 1))
            f = [[h, h+1, h+6, h+5] for h in range(4)]; V = np.array(V); f = [b if face_normal(V, b)[1] < 0 or abs(face_normal(V, b)[1]) < .15 and face_normal(V, b)[0]*nn[0] > 0 else b[::-1] for b in f]; I.lay(V, f, np.array(Q_)); I.stroke([V[0]+(0, 0, .012), V[5]+(0, 0, .012)], .030, .004, .02)
            if R.random() < .62: I.stroke([V[0]+np.array([0, -.012, 0]), V[1]+np.array([0, -.02, 0]), V[2]+np.array([0, -.02, 0])], .015, .014, .3, gap=.05)
            if R.random() < .22: I.stroke([(V[1]+V[6])/2+(0, -.02, 0), (V[2]+V[7])/2+(R.uniform(-.1, .1), -.02, 0), (V[3]+V[8])/2+(0, -.02, 0)], .013, .014, .4)
# what lies at the bottom of them: how bright it is goes into the colours
glow_ = rift.buffer(6.5).intersection(Y.ZONE.buffer(4)); west_ = P.WHOLE.difference(Y.ZONE); side_ = lambda q: 1-float(sm(.8, 5.6, rift.distance(q))) if not rift.contains(q) else 1.0          # and where there is no wall behind it, it goes over into the mist
def how_red(q): return side_(q)*float(sm(.2, 4.2, west_.distance(q)))
for i in range(-3, int(W/2)+4):
    for j in range(-3, int(D/2)+4):
        for p in pieces(glow_.intersection(box(X0+i*2, Z0+j*2, X0+(i+1)*2, Z0+(j+1)*2))):
            for t in shapely.get_parts(shapely.constrained_delaunay_triangles(p.simplify(.04))): c = list(shapely.geometry.polygon.orient(t).exterior.coords)[:-1]; b = [min(1.0, edge_r.distance(Point(a))/1.8)*(1 if rift.contains(Point(a)) else 0) for a in c]; ink(X0+i*2+1, Z0+j*2+1, "Rift").lay([at_(x, z, -2.30) for x, z in c], [[2, 1, 0]], np.array([[v, how_red(Point(a)), 0] for v, a in zip(b, c)]))
# the bridge: low kerbs, and the dark under it
if not deck.is_empty:
    a, b, c, e = deck.bounds
    for x, s in ((a, -1), (c, 1)):
        z = b-.3
        while z < e+.2: l = R.uniform(.62, .98); V, F = hewn((.34, l*.97, R.uniform(.24, .36)), R.randrange(10**6), 3, .16, 0, .04); solid(ink(x, z, "Kerb"), place(V, at_(x-s*.10, z+l/2, -.06), R.uniform(-.04, .04)), F, hx("#5c5258")*R.uniform(.86, 1.1), foot=.3); z += l
        V = np.array([at_(x, b, 0), at_(x, e, 0), at_(x, e, -1.3), at_(x, b, -1.3)]); ink(x, (b+e)/2, "Kerb").lay(V, [[0, 1, 2, 3], [3, 2, 1, 0]], np.array([hx("#2c2026"), hx("#2c2026"), hx("#5a1826"), hx("#5a1826")]))
# ivy, creeping in from the sides
def leaf(I, x, z, y, s, a, c): V = [at_(x+math.cos(a+w)*s*k, z+math.sin(a+w)*s*k*.8, y+h) for w, k, h in ((0, 1.0, 0), (.9, .72, .02), (2.2, .78, .01), (math.pi, .35, .02), (-2.2, .78, .01), (-.9, .72, .02))]; I.lay(V, [[5, 4, 3, 2, 1, 0]] if face_normal(np.array(V), [5, 4, 3, 2, 1, 0])[2] > 0 else [[0, 1, 2, 3, 4, 5]], np.tile(c, (6, 1)))
IVY = [hx(c) for c in ("#5e1c26", "#702430", "#45161f", "#7d2c34", "#381520")]
for x, z, m in B[::3]:
    if near_gap(x, z) or R.random() < .34: continue
    s0 = R.uniform(.35, .85); o = R.uniform(-.15, .7)
    for _ in range(int(9+16*s0)):
        u, v = x+m[0]*o+R.gauss(0, s0*.62), z+m[1]*o+R.gauss(0, s0*.46)
        if field.contains(Point(u, v)) and not (way.contains(Point(u, v)) and edge_w.distance(Point(u, v)) > .75): leaf(ink(u, v, "Ivy"), u, v, R.uniform(.02, .09), R.uniform(.10, .19), R.uniform(0, 6.3), R.choice(IVY)*R.uniform(.75, 1.15))
for _ in range(int(9000*MORE)):                                          # and all over the ground between the graves, in patches
    u, v = R.uniform(X0, x1), R.uniform(Z0, z1)
    if math.sin(u*.9+2)*math.sin(v*1.1)+.5*math.sin(u*.37-v*.51) < .22 or not field.contains(Point(u, v)): continue
    d = way.distance(Point(u, v))
    if .2 < d < 6.5: [leaf(ink(u, v, "Ivy"), u+R.gauss(0, .22), v+R.gauss(0, .17), R.uniform(.02, .07), R.uniform(.10, .18), R.uniform(0, 6.3), R.choice(IVY)*R.uniform(.60, 1.0)) for _ in range(3)]
# broken pieces of the way, lying about where it ends
for x, z, m in B:
    if R.random() > .42 or near_gap(x, z): continue
    o = R.uniform(-.9, .8); u, v = x+m[0]*o, z+m[1]*o; s = R.uniform(.12, .34); n = R.choice((4, 5, 5, 6)); a0 = R.uniform(0, 6.3); q = [(u+math.cos(a0+j*math.tau/n)*s*R.uniform(.75, 1.25), v+math.sin(a0+j*math.tau/n)*s*R.uniform(.6, 1.0)) for j in range(n)]
    if not field.contains(Polygon(q)): continue
    I = ink(u, v, "Chip"); h = R.uniform(.05, .11); V = np.array([at_(a, b, 0) for a, b in q]+[at_(u+(a-u)*.9, v+(b-v)*.9, h) for a, b in q]); f = [[j, (j+1) % n, n+(j+1) % n, n+j] for j in range(n)]+[list(range(n, 2*n))]; f = [b if face_normal(V, b)@(V[b].mean(0)-V.mean(0)) > 0 else b[::-1] for b in f]; solid(I, V, f, hx("#665a54")*R.uniform(.72, 1.06), hull=.022, line=.012, glint=.4)

# ---------------------------------------------------------------- the ground, painted
def paint():
    H, W_ = D*PX, W*PX; px = lambda c: np.round((np.array(c)-(X0, Z0))*PX*16).astype(np.int32); ids = np.zeros((H, W_), np.int32)
    def fill(g, img, v):
        for p in pieces(g): m = np.zeros((H, W_), np.uint8); cv2.fillPoly(m, [px(p.exterior.coords)], 255, cv2.LINE_8, 4); [cv2.fillPoly(m, [px(h.coords)], 0, cv2.LINE_8, 4) for h in p.interiors]; img[m > 0] = v
        return img
    for i, (g, c, de) in enumerate(slabs): cv2.fillPoly(ids, [px(g.exterior.coords)], i+1, cv2.LINE_8, 4)
    n = len(slabs)+1; has = ids > 0; dl = cv2.distanceTransform(has.astype(np.uint8), cv2.DIST_L2, 5)/PX; Yy, X = np.mgrid[0:H, 0:W_].astype(np.float32)/PX; r = np.random.default_rng(4)
    hill = lambda c, s: cv2.resize(np.random.default_rng(s).random((int(D/c)+3, int(W/c)+3)).astype(np.float32), None, fx=c*PX, fy=c*PX, interpolation=cv2.INTER_CUBIC)[:H, :W_]
    soft = gaussian_filter(np.random.default_rng(31).random((1024, 1024)).astype(np.float32), 5, mode="wrap"); soft = (soft-soft.mean())/soft.std(); ang = r.uniform(-.55, .55, n).astype(np.float32); a = ang[ids]; ox, oy = r.uniform(0, 900, n).astype(np.float32)[ids], r.uniform(0, 900, n).astype(np.float32)[ids]; U_, V = X*np.cos(a)+Yy*np.sin(a), Yy*np.cos(a)-X*np.sin(a)
    hand = lambda lu, lv, k: cv2.remap(soft, U_*(12/lu)+ox*k, V*(12/lv)+oy*k, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP); b1, b2, b3 = hand(1.2, .70, 1), hand(.62, .27, 2), hand(.30, .10, 3)
    tone = r.uniform(.80, 1.16, n).astype(np.float32); warm = r.uniform(-.5, .5, n).astype(np.float32); t = tone[ids]*(1+.22*(hill(2.6, 1)-.5)+.10*(sm(-.3, .05, b1)-.5)+.08*(sm(0, .35, b2)-.5)+.014*b3)*(1-.34*np.exp(-dl/.07)-.16*np.exp(-dl/.30))
    st = np.stack([.352+.020*warm[ids], np.full_like(t, .292), .248-.018*warm[ids]], -1)*t[..., None]
    mos = sm(.64, .74, hill(1.7, 41)*.6+hill(.5, 42)*.4)*sm(.0, .5, hill(6, 43)); st = st*(1-mos[..., None]*.55)+np.array([.235, .215, .120])*mos[..., None]*.55*t[..., None]
    e1, e2 = hill(.9, 21), hill(.33, 22); so = .84+.34*(hill(3.1, 23)-.5)+.30*(sm(.45, .55, e1)-.5)+.16*(sm(.4, .6, e2)-.5)+.05*b3; soil = np.stack([.212*so, .140*so, .152*so], -1); iv = sm(.52, .60, hill(1.4, 24)*.65+hill(.28, 25)*.35); soil = soil*(1-.55*iv[..., None])+np.array([.330, .110, .130])*(.70+.6*e2[..., None])*.62*iv[..., None]
    iw = np.zeros((H, W_), np.uint8); fill(way, iw, 255); dw = cv2.distanceTransform((iw > 0).astype(np.uint8), cv2.DIST_L2, 5)/PX; dirt = np.stack([.268*so, .205*so, .180*so], -1); k = sm(.1, 1.0, dw+.7*(hill(.7, 26)-.5))[..., None]; soil = soil*(1-k)+dirt*k; edge_n = cv2.distanceTransform((~has).astype(np.uint8), cv2.DIST_L2, 5)/PX; soil *= (1-.42*np.exp(-edge_n/.08)*(edge_n > 0))[..., None]
    base = np.where(has[..., None], st, soil).astype(np.float32); m = np.zeros((H, W_), np.uint8)
    for kd, x, z, yaw, lean, tilt, s in put_:
        if "tuft" in kd: continue
        hw, hd, h = SIZE[kd]; hw, hd = hw*s*.92, hd*s*.92; c_, s_ = math.cos(yaw), math.sin(yaw); cv2.fillPoly(m, [px([(x+a*hw*c_+b*hd*s_, z-a*hw*s_+b*hd*c_) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])], 255, cv2.LINE_8, 4)
    f = m.astype(np.float32)/255; dark = np.maximum(cv2.GaussianBlur(np.roll(np.roll(f, 4, 0), 5, 1), (0, 0), .16*PX)*1.15, cv2.GaussianBlur(np.roll(np.roll(f, 9, 0), 14, 1), (0, 0), .34*PX)*.95); base *= (1-.66*np.clip(dark, 0, 1))[..., None]
    wob = 1+.40*(hill(.8, 12)-.5)+.2*(hill(.3, 13)-.5); w = np.zeros((H, W_), np.float32)
    for x, z, y, s in urns:
        i0, i1, j0, j1 = [int(v) for v in (max(0, (z-Z0-7)*PX), min(H, (z-Z0+7)*PX), max(0, (x-X0-7)*PX), min(W_, (x-X0+7)*PX))]; sl = np.s_[i0:i1, j0:j1]; d = np.hypot(X[sl]-(x-X0), (Yy[sl]-(z-Z0))*1.15)*wob[sl]; w[sl] = np.maximum(w[sl], s*(.95*np.exp(-(d/1.25)**2)+.42*np.exp(-(d/2.9)**2)))
    w *= 1-.55*np.clip(dark, 0, 1); g = w[..., None]; base = base*(1+g*np.array([-.15, .95, 1.30]))+g*np.array([.0, .030, .046])
    rf = np.zeros((H, W_), np.uint8); fill(rift, rf, 255); fr = cv2.distanceTransform((rf == 0).astype(np.uint8), cv2.DIST_L2, 5)/PX; vm = np.zeros((H, W_), np.uint8); [cv2.polylines(vm, [px(lines[k])], False, 255, 3, cv2.LINE_8, 4) for k in veins]; vg = cv2.GaussianBlur(vm.astype(np.float32)/255, (0, 0), .13*PX)*1.7+cv2.GaussianBlur(vm.astype(np.float32)/255, (0, 0), .40*PX)*1.15
    red = np.exp(-(fr*wob/.80)**2)*.55+np.exp(-fr/2.2)*.16+np.clip(vg, 0, .9)
    for x, z, yw, s in graves: i0, i1, j0, j1 = [int(v) for v in (max(0, (z-Z0-3)*PX), min(H, (z-Z0+3)*PX), max(0, (x-X0-3)*PX), min(W_, (x-X0+3)*PX))]; sl = np.s_[i0:i1, j0:j1]; red[sl] = np.maximum(red[sl], .42*np.exp(-(np.hypot(X[sl]-(x-X0), (Yy[sl]-(z-Z0))*1.4)/1.5)**2))
    g = red[..., None]*(1-.4*np.clip(dark, 0, 1))[..., None]; base = base*(1+g*np.array([1.15, -.20, .05]))+g*np.array([.115, .006, .024]); base *= (1-.55*np.exp(-fr/.10)*(fr > 0))[..., None]
    base *= (1-.30*np.clip(sm(2.5, 7.5, cv2.distanceTransform((iw == 0).astype(np.uint8), cv2.DIST_L2, 5)/PX), 0, 1))[..., None]; base += (r.random((H, W_, 1))-.5)*.010
    os.makedirs(os.path.join(OUT, "yard"), exist_ok=True); cv2.imwrite(os.path.join(OUT, "yard/floor.png"), (np.clip(base, 0, 1)*255+r.random((H, W_, 1))).astype(np.uint8)[..., ::-1])
def fog():
    """The fog that lies on the ground: how thick (alpha), thick among the graves and thin where you walk, and which light is in it: blue round the flames, red along the rifts and over the open graves."""
    q = 4; h, w = D*q, W*q; X, Z = np.meshgrid(X0+(np.arange(w)+.5)/q, Z0+(np.arange(h)+.5)/q); near = lambda g, a, b: 1-sm(a, b, far(g, X, Z))
    dw = far(way, X, Z); inw = dw < 0; thick = .30+.70*sm(-2.0, 1.8, dw); thick *= sm(-1.2, 1.4, -far(field, X, Z)); thick *= 1-.80*near(rift, .2, 2.6); thick = np.maximum(thick, .16*near(rift, 0, .01)); thick *= 1-.55*(1-sm(1.2, 3.4, np.hypot(X-P.GRAVE["at"][0], Z-P.GRAVE["at"][1])))
    c = np.zeros((h, w, 3))+np.array(hx("#413b54")); blue = np.zeros((h, w)); red = .80*near(rift, -.1, 2.6)
    for u in urns: blue = np.maximum(blue, np.clip(1-np.hypot(X-u[0], (Z-u[1])*1.15)/(3.1*u[3]), 0, 1)**1.7)
    for g in graves: red = np.maximum(red, .80*np.clip(1-np.hypot(X-g[0], Z-g[1])/2.2, 0, 1)**1.2); thick *= 1-.75*np.clip(1-np.hypot((X-g[0])*.8, Z-g[1])/1.9, 0, 1)**.8
    c = c*(1-red[..., None])+np.array(hx("#5e1428"))*red[..., None]; c = c*(1-.75*blue[..., None])+np.array(hx("#25788f"))*.75*blue[..., None]
    img = np.dstack([c, np.clip(thick, 0, 1)]); img[0], img[-1], img[:, 0], img[:, -1] = 0, 0, 0, 0; cv2.imwrite(os.path.join(OUT, "yard/fog.png"), (np.clip(img, 0, 1)*255).astype(np.uint8)[..., [2, 1, 0, 3]])
if "--fog" in sys.argv: fog(); print("OK fog %.0fs" % (time.time()-T0)); sys.exit()
paint(); fog()
if "--paint" in sys.argv: print("OK painted %.0fs" % (time.time()-T0)); sys.exit()

# ---------------------------------------------------------------- out
for (k_, i, j), I in inks.items(): I.build(f"{k_}_{i}_{j}")
inkkit.export(os.path.join(OUT, "models/yard.glb"))
Q = 4; w, h = W*Q, D*Q; X, Z = np.meshgrid(X0+(np.arange(w)+.5)/Q, Z0+(np.arange(h)+.5)/Q); d = -far(field, X, Z); enc = np.clip(d*32+128, 0, 255).astype(np.uint8)
trees = unary_union([shapely.geometry.LineString([q["at"], q["to"]]) for q in P.SNAGS])          # a tree that has come down leads out over the edge
fence = []                                                               # what you cannot walk through: where the way ends and the graves begin
for g in pieces(way):
    for ring in (g.exterior, *g.interiors):
        c = list(ring.simplify(.06).coords)
        for a, b in zip(c, c[1:]):
            if rest.distance(Point((a[0]+b[0])/2, (a[1]+b[1])/2)) < .12 and trees.distance(Point((a[0]+b[0])/2, (a[1]+b[1])/2)) > 1.25: fence.append([round(v, 2) for v in (*a, *b)])
for a, b, c, e in walls: l = math.dist((a, b), (c, e)); n = np.array([-(e-b), c-a])/l*.26; q = [(a+n[0], b+n[1]), (c+n[0], e+n[1]), (c-n[0], e-n[1]), (a-n[0], b-n[1])]; fence += [[round(float(v), 2) for v in (*p, *q[(i+1) % 4])] for i, p in enumerate(q)]
reads.append([P.GATE["at"][0], P.GATE["at"][1]+.9, "gate", ["Back in five minutes.", "The ink is nine hundred years old."]])
rq = [rift.boundary.interpolate(i*3.1) for i in range(int(rift.boundary.length/3.1))]
json.dump({"at": [X0, Z0], "size": [W, D], "q": Q, "field": base64.b64encode(enc.tobytes()).decode(), "stones": out, "urns": [[round(v, 2) for v in u] for u in urns], "eyes": eyes, "watch": watch, "hands": hands, "reads": reads, "mists": [[round(v, 2) for v in q] for q in mists], "graves": [[round(v, 2) for v in g] for g in graves], "fence": fence, "glows": [[round(p.x, 2), round(p.y, 2)] for p in rq if field.distance(p) < 1.2]}, open(os.path.join(OUT, "models/yard.json"), "w"))
count = {}
for (k, i, j), I in inks.items():
    for f, m in zip(I.F, I.M): count[k] = count.get(k, 0)+len(f)-2
print("OK yard plates", len(slabs), "veins", len(veins), "fence", len(fence), "tris", count, "%.0fs" % (time.time()-T0))
