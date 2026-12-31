"""The ground of Hell (art/levels/hell.py), after the maker's picture: broad dark plateaus with fine cracks, columns at their edges that go down into the glow, walls of black rock, bones as big as boats.
python art/blender/build_hell.py   ->  assets/models/hell.glb + hell.json, assets/hell/floor.png (the ground, painted), assets/ui/map_hell.png
Blender axes: x right, y away from the camera (= -z in the game), z up. The plan itself is in x and z."""
import sys, os, math, random, json, base64, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, "../levels")]
import numpy as np, shapely, cv2
from shapely.geometry import Polygon, Point, LineString, MultiLineString
from shapely.ops import unary_union
from shapely.prepared import prep
from scipy.spatial import Voronoi, ConvexHull
import inkkit, hellkit; from hellkit import *
import hell as P
OUT = os.path.join(HERE, "../../assets"); T0 = time.time(); LOOK = "--look" in sys.argv; inkkit.CAM = Vector(VIEW); inkkit.reset(); W, D = P.SIZE; PX, LAVA, CELL = 32, -1.85, 14.0; inkkit.STEP[0] = .27
inks = {}; colliders = []; lamps = []; eyes = []; feet = []          # feet: what stands where, for the shade under it
def ink(x, y, kind="Stone"):
    k = (kind, int(x//CELL), int(-y//CELL))
    if k not in inks: inks[k] = Stone(len(inks)+1)
    return inks[k]
def ring(x, y, r, n=8): colliders.append([(x+math.cos(k*math.tau/n)*r, y+math.sin(k*math.tau/n)*r) for k in range(n)])
def shade_under(pts, k=1.0): feet.append(([(x, -y) for x, y in pts], k))
def round_under(x, y, r, k=1.0): shade_under([(x+math.cos(a*math.tau/12)*r, y+math.sin(a*math.tau/12)*r) for a in range(12)], k)
hx = lambda h: np.array(hexc(h))

# ---------------------------------------------------------------- the plan: where stone is
def blob(cx, cz, rx, rz, s): a = np.linspace(0, math.tau, 80, endpoint=False); k = 1+.055*np.sin(3*a+s)+.045*np.sin(5*a+2.1*s)+.03*np.sin(9*a+3.3*s); return Polygon(np.c_[cx+rx*k*np.cos(a), cz+rz*k*np.sin(a)])
courts = unary_union([blob(*v, i*1.7+.4) for i, v in enumerate(P.COURTS.values())]); hollow = blob(*P.HOLLOW, 5.0); ways = unary_union([LineString([a, b]).buffer(w/2) for a, b, w in P.NECKS]+[LineString(l).buffer(P.WIDE/2) for l in P.WAY]); shape = unary_union([courts, hollow, ways]); wall = unary_union([LineString([a, b]).buffer(d/2+.10) for a, b, h, d in P.CRAGS]); land = unary_union([shape, wall.buffer(.75)])
def cold(x, z): return np.where(np.asarray(x) < 35, np.clip((32-np.asarray(z, float))/15, 0, 1), 0.0)          # how far up the way it is: 0 down here, 1 under the roots
cool[0] = lambda x, y: cold(x, -np.asarray(y))
for e in (-1, 1): flames.append((P.GATE[0]+e*1.58, -P.GATE[1]-.60, .05, .55))
for n_, x, z, *a in P.SETS:
    if n_ == "brazier": flames.append((x, -z, 1.92*a[0], 1.45*a[0]))
    if n_ == "bowl": flames.append((x, -z, .66*a[0], 1.10*a[0]))
rng = np.random.default_rng(9); x0, z0, x1, z1 = land.buffer(1.9).bounds; q = np.c_[rng.uniform(x0, x1, 60000), rng.uniform(z0, z1, 60000)]; q = q[shapely.contains_xy(land.buffer(1.9), q)]; pt = shapely.points(q); d = shapely.distance(land.boundary, pt)*np.where(shapely.contains(land, pt), 1, -1); tight = shapely.contains(ways, pt) & ~shapely.contains(courts.buffer(-.8), pt); r_ = np.where(tight, 1.22, np.interp(d, [-1.9, 0, .8, 2.0, 3.2], [1.30, 1.30, 1.50, 2.35, 3.1])); r_ = np.where(shapely.contains(wall, pt), 1.7, r_); S, SR = [], []
for p, r in zip(q, r_):                                                 # broad plates inside, columns towards the edge
    if S and np.any(np.hypot(*(np.array(S)-p).T) < (np.array(SR)+r)*.5): continue
    S.append(p); SR.append(r)
V_ = Voronoi(np.array(S+[(-50, -50), (150, -50), (-50, 150), (150, 150)])); VX = V_.vertices.copy(); to = np.arange(len(VX))
def root_(i):
    while to[i] != i: i = to[i]
    return i
for a, b in V_.ridge_vertices:                                          # no splinters: ends that lie too close become one
    if a < 0 or b < 0: continue
    a, b = root_(a), root_(b)
    if a != b and math.dist(VX[a], VX[b]) < .42: VX[a] = (VX[a]+VX[b])/2; to[b] = a
edge = {}; kind = {}
for i in range(len(S)):
    r = V_.regions[V_.point_region[i]]
    if not r or -1 in r: continue
    v = []; [v.append(root_(k)) for k in r if not v or root_(k) != v[-1]]; v = v[:-1] if len(v) > 1 and v[0] == v[-1] else v
    if len(v) < 3 or Polygon(VX[v]).area > 16: continue
    c = Polygon(VX[v]).centroid; k = "wall" if wall.contains(c) else "floor" if shape.contains(c) else "bank" if land.contains(c) else None; kind[i] = (k, v, c)
    for a, b in zip(v, v[1:]+v[:1]): edge.setdefault((min(a, b), max(a, b)), []).append(i)
lines = {}
for (a, b) in edge:                                                     # stone does not break straight
    p, q = VX[a], VX[b]; l = math.dist(p, q); n = max(1, int(l/.62)); t = (q-p)/max(l, 1e-6); s = np.array([-t[1], t[0]]); lines[(a, b)] = [p]+[p+(q-p)*(j+R.uniform(-.22, .22))/n+s*R.uniform(-1, 1)*min(.13, .075*l) for j in range(1, n)]+[q]
def path(a, b): l = lines[(min(a, b), max(a, b))]; return l if a < b else l[::-1]
shoreline = land.boundary; gaps = {}; joined = {i: i for i in kind}
def plate(i):
    while joined[i] != i: i = joined[i]
    return i
style = {}
for e, cs in edge.items():
    if len(cs) < 2 or any(kind[c][0] is None for c in cs): continue
    m = np.mean(lines[e], 0); de = shoreline.distance(Point(m)); narrow = ways.contains(Point(m)) and not courts.buffer(-.7).contains(Point(m)); k = R.random()
    if (narrow and k < .92) or (de < 1.35 and k < .62): style[e] = "gap"; l = lines[e][::R.choice((-1, 1))]; g0, g1 = R.uniform(.006, .020), R.uniform(.020, .052) if not narrow else R.uniform(.030, .078); gaps[e] = unary_union([Polygon([(p[0]+nx*w, p[1]+nz*w), (q[0]+nx*v, q[1]+nz*v), (q[0]-nx*v, q[1]-nz*v), (p[0]-nx*w, p[1]-nz*w)]) for p, q, w, v, nx, nz in ((l[j], l[j+1], g0+(g1-g0)*j/(len(l)-1), g0+(g1-g0)*(j+1)/(len(l)-1), *norm((l[j][1]-l[j+1][1], l[j+1][0]-l[j][0]))) for j in range(len(l)-1))]).buffer(.006)
    elif de > 1.5 and k < .17: style[e] = "none"; joined[plate(cs[0])] = plate(cs[1])
    else: style[e] = "line"
open_at = {}
for e in gaps: [open_at.setdefault(v, []).append(e) for v in e]
chips = {}
for v, es in open_at.items():                                           # a small stone where three big ones meet
    if len(es) >= 2 and R.random() < .34 and shoreline.distance(Point(VX[v])) > .25: n = R.choice((3, 4, 4)); a0 = R.uniform(0, 6); rr = R.uniform(.20, .36); chips[v] = Polygon([(VX[v][0]+math.cos(a0+j*math.tau/n)*rr*R.uniform(.8, 1.25), VX[v][1]+math.sin(a0+j*math.tau/n)*rr*R.uniform(.7, 1.1)) for j in range(n)])
slabs = []
for i, (k, v, c) in kind.items():
    if k is None: continue
    g = Polygon([tuple(p) for a, b in zip(v, v[1:]+v[:1]) for p in path(a, b)[:-1]]); g = g if g.is_valid else g.buffer(0); cut = [gaps[e] for e in ((min(a, b), max(a, b)) for a, b in zip(v, v[1:]+v[:1])) if e in gaps]+[chips[a].buffer(.045) for a in v if a in chips]
    if cut: g = g.difference(unary_union(cut)); g = max(getattr(g, "geoms", [g]), key=lambda h: h.area)
    de = shoreline.distance(c); h = R.uniform(-.09, .05) if de < 1.3 or ways.contains(c) else 0.0
    if g.area > .12: slabs.append({"g": shapely.geometry.polygon.orient(Polygon(g.exterior).simplify(.012)), "k": k, "h": h if k == "floor" else R.uniform(-.05, .10), "id": plate(i)})
for v, g in chips.items():
    k = [kind[c][0] for e in open_at[v] for c in edge[e]]; slabs.append({"g": shapely.geometry.polygon.orient(g), "k": "floor" if "floor" in k else "bank", "h": R.uniform(-.10, -.02), "id": 10**6+v})
walk = unary_union([s["g"].buffer(.09) for s in slabs if s["k"] == "floor"]).buffer(-.09); walk = unary_union([Polygon(g.exterior, [h for h in g.interiors if Polygon(h).area > 1.2]) for g in getattr(walk, "geoms", [walk]) if g.area > 3]); parts = list(getattr(walk, "geoms", [walk])); stone = unary_union([s["g"].buffer(.08) for s in slabs]).buffer(-.08); inside = prep(stone); hop = unary_union([LineString([a[-1], b[0]]).buffer(2.4) for a, b in zip(P.WAY, P.WAY[1:])])
steps = []                                                              # columns that broke off lower down
for i, (k, v, c) in kind.items():
    if k is None and stone.distance(c) < 1.3 and not hop.contains(c) and R.random() < .10: g = Polygon(VX[v]).difference(stone.buffer(.10)).buffer(-.12, join_style="mitre"); g = max(getattr(g, "geoms", [g]), key=lambda h: h.area); steps.append({"g": shapely.geometry.polygon.orient(Polygon(g.exterior)), "k": "step", "h": -R.uniform(.45, 1.15)}) if g.area > .5 else None
tree = shapely.STRtree([s["g"].buffer(.05) for s in slabs+steps]); mask = np.zeros((D*PX, W*PX), np.uint8)
for g in getattr(stone, "geoms", [stone]): cv2.fillPoly(mask, [np.round(np.array(g.exterior.coords)*PX).astype(np.int32)], 255)
far = cv2.distanceTransform((mask > 0).astype(np.uint8), cv2.DIST_L2, 5)/PX; shore[0] = lambda x, y: far[np.clip((-np.asarray(y)*PX).astype(int), 0, D*PX-1), np.clip((np.asarray(x)*PX).astype(int), 0, W*PX-1)]
def top_at(x, y):
    """How high the stone stands here, or -9: fire."""
    h = [(slabs+steps)[i]["h"] for i in tree.query(Point(x, -y), predicate="within")]; return max(h) if h else -9.0

# ---------------------------------------------------------------- the columns: dark at the top, red where the fire shines on them
DEEPS = [0, .14, .38, .62, .92, 1.25, 1.60, 1.95]; CAPS = np.array([hx(c) for c in ("#3b2d29", "#33261f", "#2f221d", "#33221c", "#38211a", "#3d2119", "#4a2519", "#5a2b1b")]); SIDES = np.array([hx(c) for c in ("#402720", "#40271f", "#43261e", "#48271d", "#522a1d", "#62301e", "#7c3a20", "#a04e27")]); COOLS = np.array([hx(c) for c in ("#3a3a40", "#2f2f35", "#2a2b32", "#26272e", "#24242b", "#26222a", "#2d2025", "#351f20")])
def side(depth, x, z, table=SIDES):
    f = cold(x, z)[:, None]; a = np.stack([np.interp(depth, DEEPS, table[:, k]) for k in range(3)], -1); b = np.stack([np.interp(depth, DEEPS, COOLS[:, k]) for k in range(3)], -1); return a*(1-f)+b*f
low_feet = []
def column(s):
    p = np.array(s["g"].simplify(.05 if s["g"].area > 1 else .02).exterior.coords)[:-1]; p[:, 1] *= -1; p = p[::-1]; n = len(p); h = s["h"]          # Blender axes, anticlockwise
    if n < 3: return
    T = np.array([norm(p[(i+1) % n]-p[i]) for i in range(n)]); N = np.c_[T[:, 1], -T[:, 0]]; O = np.array([norm(N[i-1]+N[i]) for i in range(n)]); L = np.array([math.dist(p[i], p[(i+1) % n]) for i in range(n)]); I = ink(*p.mean(0)); mid_ = (p+np.roll(p, -1, 0))/2+N*.22; wide = min(1.0, math.sqrt(s["g"].area)/1.3)
    opened = np.array([not inside.contains(Point(a, -b)) for a, b in mid_]) if s["k"] != "step" else np.ones(n, bool); deep = np.array([np.nan]*n)
    top = np.c_[p, np.full(n, h)]; cap = np.c_[p+O*np.array([[R.uniform(-.02, .07)] for _ in p]), h-np.array([R.uniform(.22, .78) for _ in p])]; low = np.c_[p-O*np.array([[R.uniform(.10, .38)*wide] for _ in p]), np.full(n, LAVA-.25)]; low_feet.append(Polygon([(a, -b) for a, b in low[:, :2]]).buffer(.05)) if opened.any() else None; step = s["k"] == "step"; dp = lambda V: h-V[:, 2]+(1.1 if step else 0)
    for i in range(n):
        j = (i+1) % n; o = np.array([N[i][0], N[i][1], 0])
        if N[i][1] > .42: continue
        if not opened[i]:                                                # the dark between two columns
            q = np.array([top[i], top[j], top[j]-(0, 0, 1.1), top[i]-(0, 0, 1.1)]); I.lay(q, [[3, 2, 1, 0]], np.array([hx("#1b1412"), hx("#1b1412"), hx("#1a0f0d"), hx("#1a0f0d")])*(1-.25*cold(*np.array([[p[i][0]], [-p[i][1]]])))); continue
        tone = R.uniform(.82, 1.16)*(1.06 if N[i][0] < 0 else .92); k = max(1, round(L[i]/R.uniform(.62, 1.05))); at = [0]+sorted((q+R.uniform(-.25, .25))/k for q in range(1, k))+[1]; T_ = [top[i]*(1-u)+top[j]*u for u in at]; C_ = [cap[i]]+[cap[i]*(1-u)+cap[j]*u+o*R.uniform(-.03, .06)+(0, 0, R.uniform(-.30, .24)) for u in at[1:-1]]+[cap[j]]; W_ = [low[i]*(1-u)+low[j]*u+o*R.uniform(-.08, .08)*(0 < u < 1) for u in at]
        for m in range(k):                                               # one splinter after the other
            a, b, ca, cb, la, lb = T_[m], T_[m+1], C_[m], C_[m+1], W_[m], W_[m+1]; w = np.linalg.norm(b-a); u = R.uniform(.18, .82); tip = ca*(1-u)+cb*u+o*R.uniform(.02, .10); tip[2] = max(LAVA+.25, min(ca[2], cb[2])-R.choice((.10, .22, .35, .50, .85))*R.uniform(.8, 1.2)*min(1.3, w/.6)); lt = la*(1-u)+lb*u+o*R.uniform(-.06, .06); t = tone*R.uniform(.88, 1.10); red = R.uniform(.25, .75)*(R.random() < .34)*(1-float(cold(a[0], -a[1])))
            V = np.array([a, b, cb, tip, ca]); c = (side(dp(V), V[:, 0], -V[:, 1], CAPS)*(1-red)+hx("#613224")*red)*t*np.array([1.06, 1.0, 1.0, .92, 1.0])[:, None]; I.lay(V, [[4, 3, 2, 1, 0]], c)
            q = lambda v, r: v-o*r; V = np.array([q(ca, .05), q(tip, .11), q(cb, .05), lb, lt, la, q((ca+la)/2, -.03), q((cb+lb)/2, -.03), q((tip+lt)/2, -.05)]); c = side(dp(V), V[:, 0], -V[:, 1]); hot = np.array([.86, .80, .86, 1, 1, 1, 1, 1, 1])[:, None]; t1, t2 = t*R.uniform(.84, 1.02), t*R.uniform(1.0, 1.22); I.lay(V, [[6, 8, 1, 0], [5, 4, 8, 6], [8, 7, 2, 1], [4, 3, 7, 8]], [(c*hot*t1)[[6, 8, 1, 0]], (c*hot*t1)[[5, 4, 8, 6]], (c*hot*t2)[[8, 7, 2, 1]], (c*hot*t2)[[4, 3, 7, 8]]])
            z_ = o*.012; I.stroke([ca+z_, tip+z_, cb+z_], .010*R.uniform(.7, 1.3), .012, .12, gap=.05); f = float(cold(a[0], -a[1]))
            if R.random() < .80: r_ = R.uniform(.45, 1.0); I.stroke([tip+z_, (tip+lt)/2+o*.06, tip*(1-r_)+lt*r_+o*.02], .011*R.uniform(.7, 1.3), .014, .3, gap=.06)
            if R.random() < .30: g = (a+b)/2*(1-(v := R.uniform(.25, .75)))+(ca+cb)/2*v; I.stroke([g+(-.10*w, 0, .10)+z_, g+z_, g+(.12*w, 0, -.13)+z_], .009, .010, .5)
            if R.random() < .34: r1, r2 = sorted((R.uniform(.05, .9), R.uniform(.05, .9))); g = lambda r: (tip*.6+cb*.4)*(1-r)+(lt*.5+lb*.5)*r+o*.05; I.stroke([g(r1), g((r1+r2)/2)+(R.uniform(-.04, .04), 0, 0), g(r2)], R.choice((.009, .016)), .012, .5, color=INK if R.random() < .60 or f > .3 else FIRE)
            if m: I.stroke([a+z_, (a+ca)/2+z_, ca+z_], .009*R.uniform(.7, 1.3), .010, .12, gap=.05); I.stroke([ca+z_, (ca+la)/2+o*.05, la], .009*R.uniform(.6, 1.2), .014, .25, gap=.08)
    for i in range(n):
        a, b = opened[i-1] and N[i-1][1] <= .42, opened[i] and N[i][1] <= .42
        if a or b: turn = N[i-1]@N[i]; w = (.019 if turn < .75 or not (a and b) else .010)*R.uniform(.8, 1.25); z_ = np.r_[O[i], 0]*.012; I.stroke([top[i], cap[i]+z_, (cap[i]+low[i])/2+z_*2, low[i]], w, .014, .10, gap=.04 if turn > .75 else 0)
    j = 0
    for i in range(n):                                                   # the edge of the top
        k = (i+1) % n
        if opened[i]: front = N[i][1] < .1; I.stroke([top[i]+(0, 0, .004), top[k]+(0, 0, .004)], .026 if front else .021, .006, .06)
        elif s["k"] != "step": I.stroke([top[i]+(0, 0, .004), top[k]+(0, 0, .004)], .010*R.uniform(.7, 1.3), .006, .12)
        if opened[i] and N[i][1] < .2 and L[i] > .25 and R.random() < .72: q = lambda t: top[i]+(top[k]-top[i])*t-np.array([N[i][0], N[i][1], 0])*R.uniform(.055, .075)+(0, 0, .006); t0 = R.uniform(.02, .3); t1 = R.uniform(.6, .98); c = np.clip(hx("#7b6d66")*(1-.2*float(cold(p[i][0], -p[i][1]))), 0, 1); I.stroke([q(t0), q((t0+t1)/2), q(t1)], .013*R.uniform(.6, 1.3), .006, .3, gap=.12, color=tuple(c))
for s in slabs+steps: column(s)
for s in slabs: x, z = s["g"].centroid.coords[0]; q = np.array(s["g"].exterior.coords)[:-1]; ink(x, -z, "Floor").lay(np.c_[q[:, 0], -q[:, 1], np.full(len(q), s["h"])], [list(range(len(q)))[::-1] if shapely.is_ccw(s["g"].exterior) else list(range(len(q)))], np.full((len(q), 3), .5), "paved")
for s in steps: q = np.array(s["g"].exterior.coords)[:-1]; m = q.mean(0); V = np.r_[np.c_[q[:, 0], -q[:, 1]], [[m[0], -m[1]]], [[a*.72+m[0]*.28, -b*.72-m[1]*.28] for a, b in q]]; n = len(q); V = np.c_[V, np.full(len(V), s["h"])]; c = hx("#46342e")*R.uniform(.9, 1.1); C = np.r_[np.tile(c*.72+(.05, .012, 0), (n, 1)), [c*1.08], np.tile(c, (n, 1))]; ink(m[0], -m[1]).lay(V, [[(i+1) % n, i, n+1+i, n+1+(i+1) % n] for i in range(n)]+[[n+1+(i+1) % n, n+1+i, n] for i in range(n)], C)
under = unary_union([s["g"].buffer(.12) for s in slabs]).buffer(-.60)
for g in getattr(under, "geoms", [under]):                              # what is seen between the slabs is black, and where a cleft is open to the front there is a wall behind it
    for q in shapely.get_parts(shapely.constrained_delaunay_triangles(g.simplify(.06))): q = shapely.geometry.polygon.orient(q); x, z = q.centroid.coords[0]; ink(x, -z).lay([(a, -b, -.24) for a, b in list(q.exterior.coords)[:-1]], [[2, 1, 0]], np.full((3, 3), 1.0)*hx("#130d0b"))
    for l in [g.exterior, *g.interiors]:
        q = np.array(shapely.geometry.LinearRing(l.coords).simplify(.12).coords); q = q if shapely.is_ccw(l) else q[::-1]
        for a, b in zip(q, q[1:]):
            t = norm(b-a); nz = -t[0]                                   # which way it looks: towards the camera is +z
            if l is not g.exterior: nz = -nz
            if nz < -.35 and False: continue
            zz = (-.24, -.95, LAVA-.2); V = [(p[0], -p[1], h) for h in zz for p in (a, b)]; C = [hx(c) for c in ("#120c0a", "#120c0a", "#24130f", "#24130f", "#6a2d1b", "#6a2d1b")]; ink(a[0], -a[1]).lay(V, [[0, 1, 3, 2], [2, 3, 5, 4]] if l is not g.exterior else [[1, 0, 2, 3], [3, 2, 4, 5]], np.array(C)); ink(a[0], -a[1]).lay(V, [[2, 3, 1, 0], [4, 5, 3, 2]] if l is not g.exterior else [[3, 2, 0, 1], [5, 4, 2, 3]], np.array(C))

# ---------------------------------------------------------------- the lines on the ground: fine, and most of them do not go all the way
def on_floor(p): return (p[0], -p[1], .006)
def crack(p, d, l, w, z=.006, deep=0):
    pts = [np.array(p)]; n = max(2, int(l/.32))
    for _ in range(n): d = norm(np.array(d)+np.array([R.uniform(-.55, .55), R.uniform(-.45, .45)])); pts.append(pts[-1]+d*l/n)
    pts = [q for q in pts if stone.contains(Point(q))]
    if len(pts) < 2: return
    I = ink(p[0], -p[1]); I.stroke([on_floor(q) for q in pts], w, .012, .75)
    if deep and len(pts) > 2 and R.random() < .6: crack(pts[len(pts)//2], (-d[1], d[0]) if R.random() < .5 else (d[1], -d[0]), l*.45, w*.7)
for e, st in style.items():
    if st != "line": continue
    l = lines[e]; g = LineString(l); L = g.length; whole = shoreline.distance(Point(np.mean(l, 0))) < 1.6 or R.random() < .42; t0, t1 = (0, 1) if whole else (0, R.uniform(.45, .9)) if R.random() < .5 else (R.uniform(.1, .55), 1); q = [g.interpolate(t0*L+(t1-t0)*L*j/max(2, int(L/.3))) for j in range(max(2, int(L/.3))+1)]; I = ink(q[0].x, -q[0].y); w = R.uniform(.010, .021); I.stroke([on_floor((a.x, a.y)) for a in q], w, .010, .10 if whole else .45, gap=.02)
    if R.random() < .35: a = q[R.randrange(len(q))]; t = norm(np.array(l[-1])-np.array(l[0])); crack((a.x, a.y), (-t[1], t[0]) if R.random() < .5 else (t[1], -t[0]), R.uniform(.4, 1.7), R.uniform(.009, .015), deep=1)
    if R.random() < .55:                                                # one side of a crack catches the light
        j = R.randrange(len(q)-1); a, b = np.array(q[j].coords[0]), np.array(q[min(len(q)-1, j+R.randint(1, 3))].coords[0]); t = norm(b-a); s = np.array([-t[1], t[0]]); s = s if s[1] > 0 else -s; f = float(cold(a[0], a[1])); I.stroke([on_floor(p+s*(w+.012)) for p in (a, (a+b)/2, b)], .009, .006, .4, gap=.1, color=tuple(hx("#675b55")*(1-f)+hx("#5a6370")*f))
for _ in range(330):                                                    # chips, scratches, small strokes of the pen
    x, z = R.uniform(18, 70), R.uniform(8, 74)
    if not inside.contains(Point(x, z)) or shore[0](x, -z) < .2: continue
    I = ink(x, -z); k = R.random()
    if k < .34: a = math.radians(R.uniform(-12, 24)); l = R.uniform(.10, .34); I.stroke([on_floor((x, z)), on_floor((x+math.cos(a)*l*.5, z-math.sin(a)*l*.5+.01)), on_floor((x+math.cos(a)*l, z-math.sin(a)*l))], .010, .004, .5)
    elif k < .50:
        for j in range(R.randint(2, 4)): l = R.uniform(.10, .24); I.stroke([on_floor((x+j*.075, z)), on_floor((x+j*.075+l*.7, z-l*.55))], .007, .003, .5)
    elif k < .74: crack((x, z), (R.uniform(-1, 1), R.uniform(-1, 1)), R.uniform(.35, .9), .010)
    else: I.stroke([on_floor((x, z)), on_floor((x+R.uniform(.03, .07), z+.02))], .016, .004, .2)

# ---------------------------------------------------------------- what stands on it
def block(x, y, z, size, c, seed=None, yaw=0.0, back=0.0, side=0.0, coll=False, **kw):
    a = {k: kw.pop(k) for k in ("chops", "chop", "taper", "tilt", "top") if k in kw}; V, F = hewn(size, R.randrange(10**6) if seed is None else seed, **{"chops": 4, "chop": .2, **a}); V = place(V, (x, y, z), yaw, back, side); solid(ink(x, y), V, F, c, **kw)
    if coll: colliders.append([(v[0], v[1]) for v in V if v[2] < z+1.2])
    return V
def crag(a, b, high, depth):
    """A wall: tall splinters of the same stone, shoulder to shoulder."""
    a, b = np.array(a), np.array(b); L = math.dist(a, b); t = (b-a)/L; s = np.array([t[1], -t[0]]) if t[0]*1 > 0 else np.array([-t[1], t[0]]); s = s if s[1] < 0 else -s          # s: away from the camera
    for row, (off, k0, w0) in enumerate(((.30, 1.0, 1.9), (-.05, .62, 1.55), (-.42, .30, 1.0))):
        n = max(2, round(L/(w0*.72)))
        for k in range(n+(row == 0)):
            u = (k+R.uniform(.2, .8))/n if row else k/n; p = a+t*L*min(1.02, u)+s*off*depth; h = high*k0*R.uniform(.72, 1.12)*(1-.30*abs(2*u-1)**2); w = w0*R.uniform(.8, 1.25); x, y = p[0], -p[1]; b_ = top_at(x, y); b_ = -.12 if b_ > -.5 else LAVA-.2; c = shade(hexc("#302622"), R.uniform(.80, 1.12)*(.88 if row == 0 else 1)); f = float(cold(p[0], p[1])); c = tuple(np.array(c)*(1-f)+np.array(hexc("#3d424c"))*f)
            block(x, y, b_, (w, w*R.uniform(.62, .85), h-b_), c, yaw=R.uniform(-.5, .5), back=R.uniform(.02, .12), side=R.uniform(-.09, .09), chops=4, chop=.34, taper=R.uniform(.05, .13), tilt=.10, top=.95, hull=.044, line=.019, glint=.7, foot=.35 if b_ > -.5 else 0)
            if row and R.random() < (.10 if f < .3 else 0): I = ink(x, y); z = b_+(h-b_)*R.uniform(.25, .6); I.stroke([(x+R.uniform(-.2, .2), y-w*.42, z+.7), (x+R.uniform(-.2, .2), y-w*.45, z+.35), (x+R.uniform(-.25, .25), y-w*.45, z)], .035, .03, .5, color=FIRE)
        if row == 2:
            for _ in range(int(L*1.3)): u = R.random(); p = a+t*L*u-s*(depth*.5+R.uniform(.1, .7)); rubble(p[0], -p[1], R.uniform(.16, .42))
    q = [a+s*depth*.55, b+s*depth*.55, b-s*depth*.52, a-s*depth*.52]; shade_under([(x, -z) for x, z in q], 1.0)
def rubble(x, y, s, c=None):
    if top_at(x, y) < -.5: return
    f = float(cold(x, -y)); c = c or tuple(np.array(hexc("#4b423e"))*(1-f)+np.array(hexc("#434955"))*f); block(x, y, -.03, (s, s*R.uniform(.7, .95), s*R.uniform(.45, .85)), shade(c, R.uniform(.8, 1.12)), yaw=R.uniform(0, 3), chops=5, chop=.36, tilt=.16, top=.5, hull=.024, line=.017, glint=.4); round_under(x, y, s*.52, .8)
for a in P.CRAGS: crag(*a)
def spire(x, z, h):
    """Splinters that stand in the fire, black above and red below."""
    y = -z; b = LAVA-.2
    for k in range(R.randint(2, 4)):
        a = R.uniform(0, 6.28); d = R.uniform(.45, 1.0) if k else 0; hh = (h-b)*(1 if k == 0 else R.uniform(.45, .8)); w = (.95+.10*h)*R.uniform(.75, 1.15); block(x+math.cos(a)*d, y+math.sin(a)*d*.6, b, (w, w*.75, hh), shade(hexc("#2c211d"), R.uniform(.85, 1.1)), yaw=R.uniform(-.6, .6), side=R.uniform(-.13, .13), chops=3, chop=.3, taper=.13, tilt=.08, top=1.2, hull=.040, line=.018)
    low_feet.append(Point(x, z).buffer(.9))
def fang(x, z, h, lean):
    y = -z; b = top_at(x, y); b = -.10 if b > -.6 else LAVA-.2; h -= b; I = ink(x, y); c = hexc("#6f5d51") if b > -1 else hexc("#50382f"); Q = curve([(x, y, b), (x+lean*h*.05, y, b+h*.34), (x+lean*h*.24, y-.04, b+h*.70), (x+lean*h*.58, y-.08, b+h)], 4); m = len(Q); tube(I, Q, [.150*h*(1-(j/(m-1))**1.5)+.012 for j in range(m)], c, 6, .036, flat=True)
    for k in range(3): i = R.randrange(1, m-4); u = R.uniform(-.09, .09)*h; I.stroke([Q[i+j]-VIEW*.155*h*(1-((i+j)/(m-1))**1.5)+(u*(1-(i+j)/m), 0, 0) for j in range(4)], .014, .008, .5)
    if b > -1:
        for k in range(3): a = R.uniform(0, 6.28); rubble(x+math.cos(a)*.17*h, y+math.sin(a)*.12*h-.05, R.uniform(.12, .24))
        ring(x, y, .13*h+.05); round_under(x, y, .20*h)
def skull_(x, z, s, yaw, horns): skull(ink(x, -z), (x, -z, .08*s-.02), s*1.25, yaw, horns, .20); f = foot_of((x, -z), s*1.25, yaw, .50, .62); colliders.append(f); shade_under(f, 1.0)
def ribs(x, z, s, yaw): gone = {(R.randrange(1, 4), R.choice((-1, 1))), (R.randrange(4, 8), R.choice((-1, 1)))}; ribcage(ink(x, -z), (x, -z, 0), s*1.35, yaw, gone=gone); f = [tuple(place([(a, b, 0)], (x, -z, 0), yaw, 0, 0, s*1.35)[0][:2]) for a, b in ((-.85, -1.6), (.85, -1.6), (.85, 1.7), (-.85, 1.7))]; colliders.append(f); shade_under(f, .55)
def bowl(x, z, s):
    y = -z; I = ink(x, y); c = hexc("#4b3e37"); a0 = -1.571
    for k in range(4): a = a0+k*math.pi/2+.0; d = np.array([math.cos(a), math.sin(a), 0]); q = np.array([x, y, 0]); tube(I, [q+d*.30*s+(0, 0, .44*s), q+d*.36*s+(0, 0, .22*s), q+d*.47*s+(0, 0, 0)], [.045*s, .042*s, .050*s], c, 5, .022, flat=True)
    lathe(I, (x, y, 0), [(.10*s, .24*s), (.30*s, .30*s), (.46*s, .46*s), (.53*s, .66*s), (.56*s, .70*s), (.50*s, .70*s), (.44*s, .60*s)], c, 16, .030); n = 16; V = [(x+math.cos(a)*.47*s, y+math.sin(a)*.47*s, .63*s) for a in [k*math.tau/n for k in range(n)]]; I.mesh(V, [list(range(n))], hexc("#c2481c"), hull=0, mat="glow")
    I.stroke([(x+math.cos(a)*.55*s, y+math.sin(a)*.55*s, .705*s) for a in [k*math.tau/18 for k in range(19)]], .022, .003, .02); d = np.array([0, -1, 0]); tube(I, [np.array([x, y, .22*s])+d*.44*s, np.array([x, y, .52*s])+d*.555*s, np.array([x, y, .86*s])+d*.60*s], [.052*s, .058*s, .018*s], shade(c, 1.1), 5, .024, flat=True)
    for k in range(6): a = R.uniform(0, 6.28); u = R.uniform(0, .30)*s; V, F = hewn((.17*s, .14*s, .12*s), R.randrange(999), 3, .3, tilt=.2); solid(I, V+(x+math.cos(a)*u, y+math.sin(a)*u, .60*s), F, hexc("#2a1713"), .012, .010, glint=0)
    ring(x, y, .46*s); round_under(x, y, .56*s, 1.1)
def brazier(x, z, s):
    """A small tower, open at the sides, with a crown of thorns and fire in it."""
    y = -z; I = ink(x, y); c = hexc("#4c433f"); yaw = .62
    block(x, y, -.04, (1.36*s, 1.36*s, .40*s), shade(c, .92), yaw=yaw, chops=3, chop=.12, tilt=.02, foot=.35, line=.018); block(x, y, .34*s, (1.10*s, 1.10*s, .16*s), shade(c, 1.05), yaw=yaw, chops=2, chop=.10, tilt=.02); block(x, y, .48*s, (.86*s, .86*s, 1.02*s), c, yaw=yaw, chops=2, chop=.08, taper=.055, tilt=.012, line=.018); block(x, y, 1.48*s, (.98*s, .98*s, .20*s), shade(c, 1.10), yaw=yaw, chops=3, chop=.12, tilt=.02)
    for e in (-1, 1):                                                    # slits, and the fire behind them
        q = np.array([math.cos(yaw+(0 if e > 0 else -math.pi/2)), math.sin(yaw+(0 if e > 0 else -math.pi/2)), 0]); q = q if q[1] < 0 else -q; t = np.array([-q[1], q[0], 0])
        for u, h in ((-.17, .84), (.16, 1.16)): m = np.array([x, y, h*s])+q*(.436+.030-.040*(h-.48))*s+t*u*s; V = [m+t*a*s+np.array([0, 0, b*s]) for a, b in ((0, -.17), (.062, -.04), (.055, .06), (0, .17), (-.055, .06), (-.062, -.04))]; F = [[0, 1, 2, 3, 4, 5]]; F = F if face_normal(np.array(V), F[0])@q > 0 else [F[0][::-1]]; I.mesh(V, F, hexc("#e0702c"), hull=0, mat="glow"); I.stroke(V+V[:1], .028, .003, .02)
    lathe(I, (x, y, 0), [(.26*s, 1.64*s), (.44*s, 1.72*s), (.55*s, 1.90*s), (.60*s, 2.04*s), (.54*s, 2.04*s), (.46*s, 1.94*s)], hexc("#4a3b34"), 14, .034); n = 14; I.mesh([(x+math.cos(a)*.50*s, y+math.sin(a)*.50*s, 1.96*s) for a in [k*math.tau/n for k in range(n)]], [list(range(n))], hexc("#cf5320"), hull=0, mat="glow")
    for k in range(7): a = -1.571+k*math.tau/7; d = np.array([math.cos(a), math.sin(a), 0]); q = np.array([x, y, 0]); thorn(I, q+d*.50*s+(0, 0, 1.74*s), q+d*.74*s+(0, 0, 2.52*s), .115*s, d*.16*s, hexc("#4b3f39"), .026, 5)
    colliders.append([(x+math.cos(yaw+k*math.pi/2+.785)*.86*s, y+math.sin(yaw+k*math.pi/2+.785)*.86*s) for k in range(4)]); shade_under(colliders[-1], 1.1)
def link_chain(a, b, sag, r=.17):
    """Links, one flat, the next on edge."""
    a, b = np.array(a, float), np.array(b, float); L = math.dist(a, b)*1.05+sag*.5; n = max(3, int(L/(r*2.02))); at = lambda u: a*(1-u)+b*u-np.array([0, 0, sag*4*u*(1-u)]); c = hexc("#4a3c36")
    for k in range(n):
        p, t = at((k+.5)/n), norm(at((k+1)/n)-at(k/n)); s = norm(np.cross(t, (0, 0, 1))); g = np.cross(s, t); s, g = (s, g) if k % 2 else (g, s); o = [(-1, -.5), (-.55, -.92), (.55, -.92), (1, -.5), (1, .5), (.55, .92), (-.55, .92), (-1, .5)]; tube(ink(p[0], p[1]), [p+t*u*r*1.30+s*w*r*.66 for u, w in o], [.052*r/.17]*8, c, 5, .020, closed=True)
posts = {}
def post(x, z, h=2.0):
    y = -z; b = top_at(x, y); b = -.10 if b > -.6 else LAVA-.2; c = shade(hexc("#4a403c"), R.uniform(.9, 1.08)); s = R.uniform(-.09, .09); V = block(x, y, b, (.86, .80, h-b), c, yaw=.25+R.uniform(-.2, .2), side=s, chops=4, chop=.26, taper=.035, tilt=.03, top=.35, hull=.042, line=.020, foot=.3 if b > -1 else 0); q = np.array([x+math.sin(s)*(h-b)*.72, y, b+(h-b)*.74]); tube(ink(x, y), [q+(math.cos(a)*.47, math.sin(a)*.46, 0) for a in [.25+k*math.pi/4 for k in range(8)]], [(.045, .105)]*8, hexc("#3b322f"), 4, .024, flat=True, closed=True)
    if b > -1: ring(x, y, .48); round_under(x, y, .60)
    else: low_feet.append(Point(x, z).buffer(.6))
    return q+(0, -.48, 0)
def chain(x0, z0, x1, z1, sag):
    for p in ((x0, z0), (x1, z1)):
        if p not in posts: posts[p] = post(*p)
    link_chain(posts[(x0, z0)], posts[(x1, z1)], sag)
def root(x, z, side):
    """It comes down out of the dark and holds the earth together."""
    y = -z; I = ink(x, y); c = hexc("#2f2624")
    for k in range(4):
        a = R.uniform(-.8, .8); Q = curve([(x+side*R.uniform(-.6, .3), y+R.uniform(.6, 1.6), 5.4), (x+side*(.2+.3*k), y+R.uniform(.1, .7), 3.4), (x+side*R.uniform(.0, .7)+a*.3, y+R.uniform(-.3, .3), 1.7), (x+side*R.uniform(-.4, 1.0)+a*.6, y+R.uniform(-.9, .1), .25), (x+side*R.uniform(-.6, 1.6)+a, y+R.uniform(-1.5, -.4), .02)], 4); m = len(Q); r = R.uniform(.10, .25); tube(I, Q, [r*(1.2-1.1*(j/(m-1))) for j in range(m)], c, 6, .030)
        for j in range(3): i = R.randrange(3, m-2); p = Q[i]; d = norm((R.uniform(-1, 1), R.uniform(-.8, .1), -.6)); tube(I, [p, p+d*.5+(0, 0, .1), p+d*R.uniform(.8, 1.4)], [r*.4, r*.25, .008], c, 5, .018)
    ring(x, y, .34); round_under(x, y, .8)

# ---------------------------------------------------------------- the way up, the deep gate, the throne
RUNES = [[(0, -1, 0, 1), (0, 1, .8, .45), (.8, .45, 0, -.1)], [(-.5, -1, -.5, 1), (-.5, 1, .5, .4), (.5, .4, .5, -1)], [(-.6, .7, .6, 1), (.6, 1, -.5, -.6), (-.5, -.6, .6, -1)], [(0, -1, 0, 1), (0, 1, .7, .3), (0, 1, -.7, .3)], [(-.6, -1, -.6, .6), (-.6, .6, .6, .6), (.6, .6, .6, -1), (.6, -1, -.6, -1)], [(0, 1, .7, 0), (.7, 0, 0, -1), (0, -1, -.7, 0), (-.7, 0, 0, 1)], [(-.6, 1, .5, .2), (.5, .2, -.5, -.3), (-.5, -.3, .6, -1)], [(-.6, .8, 0, -1), (0, -1, .6, .8), (.6, .8, -.6, .8)]]
def rune(I, q, w, h):
    """A sign nobody reads any more."""
    for a, b, c, d in R.choice(RUNES): I.stroke([q(a*w, b*h), q((a+c)/2*w, (b+d)/2*h), q(c*w, d*h)], .052, .003, .06, .06, color=hexc("#b4481c")); I.stroke([q(a*w, b*h), q((a+c)/2*w, (b+d)/2*h), q(c*w, d*h)], .026, .002, .06, .06, color=hexc("#ffb05a"))
def gateway(x, z):
    """Two pillars and the horned arch between them, broken at the top. Signs burn in it, and what burns there runs out at its feet."""
    y = -z; c = hexc("#4b423f"); G = .80; X = lambda p: place(np.atleast_2d(p), (x, y, 0), .10, .07, 0, G); I = ink(x, y)
    def slab(px, py, pz, size, col, **kw): V, F = hewn(size, R.randrange(10**6), kw.pop("chops", 3), kw.pop("chop", .12), kw.pop("taper", 0), .018); solid(I, X(V+(px, py, pz)), F, col, **kw)
    for e in (-1, 1):
        px = e*2.0; slab(px, 0, -.05, (1.22, 1.10, .50), shade(c, .9), foot=.35, line=.019); slab(px, 0, .43, (1.0, .92, .24), shade(c, 1.02)); slab(px, 0, .65, (.78, .72, 2.05), c, taper=.02, chops=2, line=.019); slab(px, 0, 2.66, (1.06, .98, .26), shade(c, 1.12)); f = X([(px-.17, -.375, .80), (px+.17, -.375, .80), (px+.16, -.345, 2.56), (px-.16, -.345, 2.56)]); I.lay(f, [[0, 1, 2, 3]], np.array([hx("#6b3420"), hx("#6b3420"), hx("#5a3024"), hx("#5a3024")])); I.stroke(list(f)+[f[0]], .024, .004, .03)
        for k in range(3): rune(I, lambda u, v, k=k: X((px+u, -.385+.01*k, 1.14+.56*k+v))[0], .115, .20)
        n = 8; a1 = 1.10 if e < 0 else 1.18; A = lambda a, r: np.array([e*(math.cos(a)*r), 0, 2.90+math.sin(a)*r*1.18]); lo_, hi_ = 1.66, 2.38; O = [A(a1*k/n, hi_-.05*k/n) for k in range(n+1)]; N = [A(a1*k/n, lo_+.06*k/n) for k in range(n+1)]; m = n+1; V = [p+(0, dy, 0) for dy in (-.36, .36) for q in (O, N) for p in q]; f = lambda q_: q_ if e > 0 else q_[::-1]
        F = [f([k, k+1, m+k+1, m+k]) for k in range(n)]+[f([2*m+k+1, 2*m+k, 3*m+k, 3*m+k+1]) for k in range(n)]+[f([2*m+k, 2*m+k+1, k+1, k]) for k in range(n)]+[f([m+k, m+k+1, 3*m+k+1, 3*m+k]) for k in range(n)]+[f([n, 2*m+n, 3*m+n, m+n])]; V = X(np.array(V)); F = F if face_normal(V, F[0])[1] < 0 else [q_[::-1] for q_ in F]; solid(I, V, F, shade(c, 1.03), edge=.45, line=.020, vary=.03)
        for q_ in (range(m), range(m, 2*m), range(2*m, 3*m)): I.stroke([V[k] for k in q_], .034, .006, .04)
        J = [[A(a1*(k+.25)/(n+.6), r)+(0, -.366, 0) for k in range(n+1)] for r in (1.86, 2.18)]; V2 = X(np.array(J[0]+J[1])); I.lay(V2, [q_ if face_normal(V2, q_)[1] < 0 else q_[::-1] for q_ in ([k, k+1, m+k+1, m+k] for k in range(n))], np.tile(hx("#5e3022"), (2*m, 1))); [I.stroke(list(V2[i*m:(i+1)*m]), .022, .004, .04) for i in (0, 1)]
        for k in range(5): a = a1*(k+.62)/5.3; p = A(a, 2.02); rune(I, lambda u, v, p=p, a=a: X(p+(e*(u*math.sin(a)*-1+v*math.cos(a)*0)+0, -.38, u*math.cos(a)*0+v))[0], .105, .165)
        for a, l, up in ((.06, .75, .05), (.42, 1.35, 1.0), (.84, 1.25, 1.35)): p = A(a, hi_-.08); d = norm((e*math.cos(a), 0, math.sin(a)*1.1)); w = d*(1-.45*up)+np.array([0, 0, .62*up]); thorn(I, X(p)[0], X(p+w*l)[0], .23 if up > .5 else .16, X(d*.16*l)[0]-X((0, 0, 0))[0], shade(c, 1.05), .036, 5)
        p = (O[-1]+N[-1])/2; thorn(I, X(p+(e*.12, 0, -.10))[0], X(p+(-e*.30, -.05, 1.05))[0], .29, (0, 0, 0), shade(c, 1.1), .036, 5); thorn(I, X(p+(e*.10, 0, .05))[0], X(p+(-e*.36, -.05, -.95))[0], .26, (0, 0, 0), c, .036, 5)          # its two ends, like blades
        q = X((px-e*.05, -.56, .60))[0]; z_ = -q[2]+.012; g = [q+(0, .10, .75), q+(.02, .04, .30), q+(.03, -.02, z_+.10), q+(.02, -.16, z_)]
        for w, cc in ((.105, hexc("#b8421a")), (.070, hexc("#ee8a30")), (.030, hexc("#ffd070"))): I.stroke(g, w, .010, .35, color=cc)
        for rx, ry, cc, h_ in ((.52, .30, "#a63a17", 0), (.40, .21, "#e87a2a", .004), (.22, .10, "#ffc861", .008)): a_ = [k*math.tau/16 for k in range(16)]; o_ = [(q[0]-e*.06+math.cos(a)*rx*(1+.22*math.sin(3*a+e)+.10*math.sin(7*a)), q[1]-.24+math.sin(a)*ry*(1+.2*math.sin(2*a+1)), .010+h_) for a in a_]; I.mesh(o_, [list(range(16))], hexc(cc), hull=0, mat="glow")
        f = [tuple(v[:2]) for v in X([(px+a*.64, b*.58, 0) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])]; colliders.append(f); shade_under(f, 1.1)
def deep_gate(x, z):
    """The biggest skull of all is a gate. Its teeth are shut, there is a red light behind them, and from this side there is nothing to take hold of."""
    y = -z; I = ink(x, y); s = 2.75; skull(I, (x, y+.55, .30), s, -.10, 2, .16, shade(BONE, .96), eyes=hexc("#1d0906"), line=1.7); block(x, y+.1, -.05, (3.2, 1.7, .32), shade(STONE, .9), chops=5, chop=.18, foot=.3)
    for e in (-1, 1): block(x+e*1.55, y-.25, 0, (1.0, .9, 1.25), shade(STONE, .95), yaw=e*.3, chops=5, chop=.3, top=.7, taper=.06)
    M = skull_model(); q = []; [eyes.append([round(float(v), 2) for v in (lambda p: (p[0], p[2], -p[1]))(place([(e*.205, -.42, .600)], (x, y+.55, .30), -.10, .16, 0, s)[0])]) for e in (-1, 1)]
    for u, v in ((.07, 1.17), (.03, 1.07), (.08, 1.00), (.02, .92), (.05, .85)): h = M["tree"].ray_cast(Vector((u, -2, v)), Vector((0, 1, 0)))[0]; q.append(place([np.array(h)+(0, -.012, 0)], (x, y+.55, .30), -.10, .16, 0, s)[0])
    for w, cc in ((.17, hexc("#8e2f14")), (.10, hexc("#f07a2a")), (.045, hexc("#ffc766"))): I.stroke(q, w, .02, .5, color=cc)
    a, b = np.array([x-2.05, y-.85, 1.0]), np.array([x+2.05, y-.85, 1.0]); link_chain(a, b, .28, .22); [I.stroke([(x-.95, y-1.02, .33), (x-.3, y-1.10, .31), (x+.35, y-1.10, .31), (x+.95, y-1.02, .33)], w, .006, .5, color=cc) for w, cc in ((.075, hexc("#a8401a")), (.035, hexc("#ffb050")))]; colliders.append([(x-2.1, y-.75), (x+2.1, y-.75), (x+2.1, y+1.6), (x-2.1, y+1.6)]); shade_under(colliders[-1], 1.1); lamps.append([x, 1.2, z+1.6, 5.0, .8])
def throne(x, z):
    """Everything in Hell was built round this chair. It is far too big, and so is he."""
    y = -z; I = ink(x, y); c = hexc("#443a37"); cl = hexc("#574c48")
    for k, (rx, d0, d1) in enumerate(((5.0, -3.9, 1.6), (4.2, -3.0, 1.6))):          # two steps, cut out of columns
        n = 12; o = [(x-rx, y+d1)]+[(x-rx*math.cos(a)*(1+.03*math.sin(5*a)), y+(d0+.9)*(.35+.65*math.sin(a))) for a in [math.pi*j/(n-1) for j in range(n)]]+[(x+rx, y+d1)]; o = [(a+R.uniform(-.10, .10), b+R.uniform(-.08, .08)) for a, b in o]; m = len(o); lo, hi = .30*k-.02, .30*k+.30; V = [(a, b, lo) for a, b in o]+[(a, b, hi) for a, b in o]; ce = (x, y+.2); I2 = [(a*.90+ce[0]*.10, b*.90+ce[1]*.10, hi) for a, b in o]; V += I2
        F = [[2*m+j for j in range(m)]]+[[m+j, m+(j+1) % m, 2*m+(j+1) % m, 2*m+j] for j in range(m)]+[[j, (j+1) % m, m+(j+1) % m, m+j] for j in range(m)]; solid(I, V, F, [shade(cl, .86)]+[shade(cl, .94) for _ in range(m)]+[shade(c, .95)]*m, .040, .030, .5, .05); g_ = Polygon(o)
        for j in range(1, m-1): a, b = o[j]; I.stroke([(a, b, hi+.006), (a+(x-a)*.12, b+(y-b)*.30, hi+.006), (a+(x-a)*.20, b+(y-b)*.55, hi+.006)], .024, .014, .25); I.stroke([(a, b-.01, hi), (a, b-.01, lo)], .026, .004, .1)
        if k == 0: colliders.append(o); shade_under(o, .9)
    z0 = .60; block(x, y+.35, z0, (4.3, 2.5, 1.30), shade(c, .92), chops=2, chop=.08, tilt=.01, line=.022)          # the seat
    for e in (-1, 1):                                                     # the arms end in heads
        block(x+e*2.62, y-.35, z0, (1.18, 3.5, 2.05), c, chops=3, chop=.10, tilt=.015, line=.022); block(x+e*2.62, y-.40, z0+2.03, (1.42, 3.8, .36), shade(cl, .95), chops=4, chop=.12, tilt=.015, line=.020); skull(I, (x+e*2.62, y-2.42, z0+.62), 1.18, e*.10, 0, .10)
        for a, L in ((-.9, 1.0), (.2, .8)): ringed(I, [(x+e*3.10, y+a, z0+1.4), (x+e*3.62, y+a-.08, z0+1.55), (x+e*4.0, y+a-.12, z0+2.2+L*.3)], .20, HORN, 7, 4)
    hs = [5.3, 6.7, 7.5, 8.0, 7.7, 6.5, 5.5]                               # the back: columns like the pipes of an organ
    for k, h in enumerate(hs):
        px = x+(k-3)*.93; hh = h+R.uniform(-.1, .1); m = 6; r = .60; o = [(px+math.cos(a)*r, y+1.95+math.sin(a)*r*.86) for a in [math.pi/6+j*math.pi/3 for j in range(m)]]; tz = [z0+hh+R.uniform(-.12, .12) for _ in o]; V = [(a, b, z0) for a, b in o]+[(a, b, z0+hh*.5) for a, b in o]+[(a, b, t) for (a, b), t in zip(o, tz)]; solid(I, V, [[2*m+j for j in range(m)]]+[[i*m+j, i*m+(j+1) % m, (i+1)*m+(j+1) % m, (i+1)*m+j] for i in range(2) for j in range(m)], shade(c, R.uniform(.92, 1.08)), .044, .034, .3, .04)
        for _ in range(4): u, v = R.uniform(-.30, .30), z0+R.uniform(1.5, hh-.6); I.stroke([(px+u, y+1.95-r*.88, v), (px+u+R.uniform(-.05, .05), y+1.95-r*.88, v-R.uniform(.4, 1.1))], .018, .012, .5)
        if k < 6:
            for l, w, cc in ((0, .15, hexc("#8e3416")), (.01, .09, hexc("#e8752a")), (.02, .035, HOT)): I.stroke([(px+.465, y+1.50-l, z0+1.2), (px+.465+R.uniform(-.02, .02), y+1.50-l, z0+hh*.5), (px+.465, y+1.50-l, z0+min(hh, hs[k+1])-.35)], w, .008, .25, color=cc)          # the fire behind it
        thorn(I, (px, y+1.95, z0+hh-.05), (px+(k-3)*.10, y+1.80, z0+hh+(1.0 if k % 2 else .65)), .22, (0, 0, 0), HORN, .032, 5)
    for e in (-1, 1): ringed(I, [(x+e*2.9, y+1.8, z0+4.2), (x+e*4.1, y+1.6, z0+4.7), (x+e*5.0, y+1.3, z0+5.9), (x+e*5.0, y+.9, z0+7.3), (x+e*4.2, y+.5, z0+8.3)], .62, hexc("#3e332e"), 11, 13, .05)
    colliders.append([(x-3.4, y-1.4), (x+3.4, y-1.4), (x+3.4, y+2.6), (x-3.4, y+2.6)])
if not LOOK or "throne" in sys.argv: throne(*P.THRONE)
gateway(*P.GATE); deep_gate(*P.DEEP); NAMES = {"skull": skull_, "ribs": ribs}
for name, *a in P.SETS: NAMES.get(name, globals().get(name))(*a)
for _ in range(150):                                                    # loose stones, mostly along the walls and edges
    g = R.choice(parts); p = g.exterior.interpolate(R.uniform(0, g.exterior.length)); x, z = p.x+R.uniform(-1.3, 1.3), p.y+R.uniform(-1.3, 1.3)
    if walk.buffer(-.22).contains(Point(x, z)) and not any(Polygon(c).distance(Point(x, -z)) < .15 for c in colliders if len(c) > 2): rubble(x, -z, R.choice((.12, .15, .2, .26, .34)))
for s in slabs:                                                         # nobody walks into the walls
    if s["k"] != "floor": colliders.append([(x, -z) for x, z in list(s["g"].exterior.coords)[:-1]])

# ---------------------------------------------------------------- the ground, painted: every plate with its own hand, dark towards the cracks, warm round the fires, shade under what stands on it
def paint():
    H, W_ = D*PX, W*PX; ids = np.zeros((H, W_), np.int32); real = []
    for s in sorted(slabs, key=lambda s: -s["g"].area):
        if s["id"] not in real: real.append(s["id"])
        cv2.fillPoly(ids, [np.round(np.array(s["g"].buffer(.02).exterior.coords)*PX*16).astype(np.int32)], real.index(s["id"])+1, cv2.LINE_8, 4)
    n = len(real)+1; has = ids > 0; ed = np.zeros((H, W_), bool); ed[:, 1:] |= ids[:, 1:] != ids[:, :-1]; ed[1:] |= ids[1:] != ids[:-1]; dl = cv2.distanceTransform((~ed).astype(np.uint8), cv2.DIST_L2, 5)/PX; Y, X = np.mgrid[0:H, 0:W_].astype(np.float32)/PX
    r = np.random.default_rng(4); hill = lambda c, s: cv2.resize(np.random.default_rng(s).random((int(D/c)+3, int(W/c)+3)).astype(np.float32), None, fx=c*PX, fy=c*PX, interpolation=cv2.INTER_CUBIC)[:H, :W_]
    from scipy.ndimage import gaussian_filter; soft = gaussian_filter(np.random.default_rng(31).random((1024, 1024)).astype(np.float32), 5, mode="wrap"); soft = (soft-soft.mean())/soft.std(); ang = r.uniform(-.55, .55, n).astype(np.float32)+np.where(r.random(n) < .25, 1.2, 0).astype(np.float32); a = ang[ids]; ox, oy = r.uniform(0, 900, n).astype(np.float32)[ids], r.uniform(0, 900, n).astype(np.float32)[ids]; U, V = X*np.cos(a)+Y*np.sin(a), Y*np.cos(a)-X*np.sin(a)
    hand = lambda lu, lv, k: cv2.remap(soft, U*(12/lu)+ox*k, V*(12/lv)+oy*k, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)          # brush marks, long one way and thin the other
    b1, b2, b3 = hand(1.2, .70, 1), hand(.62, .27, 2), hand(.30, .09, 3); big = hill(2.6, 1)*.6+hill(1.1, 2)*.4; tone = r.uniform(.94, 1.06, n)[ids]
    t = tone*(1+.20*(big-.5)+.085*(sm(-.30, .05, b1)-.5)+.065*(sm(.45, .75, b1)-.5)+.042*(sm(0, .35, b2)-.5)+.012*b3)
    mott = hill(.55, 3)*.6+hill(.24, 5)*.4; t *= 1-.075*sm(.60, .66, mott)*sm(.35, .6, hill(3.0, 6)); edge_ = .75+.5*hill(.5, 8); t *= 1-.30*np.exp(-dl/.065)-.17*np.exp(-dl/(.30*edge_))
    f = cold(X, Y).astype(np.float32); light = .86+.16*np.exp(-(((X-44)/9.5)**2+((Y-54)/8)**2)); base = np.stack([.268-.060*f, .232-.004*f, .222+.050*f], -1)*1.0*(t*light)[..., None]; base *= np.stack([1+.035*(hill(4, 9)-.5), np.ones_like(t), 1-.05*(hill(4, 9)-.5)], -1)
    gy, gx = np.gradient(cv2.GaussianBlur(dl, (0, 0), 1.2)); chip = sm(.25, .8, (-gy*.85+gx*.45)*PX)*np.exp(-((dl-.050)/.030)**2)*sm(.42, .60, hill(.42, 11))*(.35+.65*np.exp(-far/.9)); base += chip[..., None]*np.array([.125, .108, .100])*(.8+.4*f[..., None]*np.array([-.5, 0, .6]))
    dark = np.zeros((H, W_), np.float32)
    for q, k in feet: m = np.zeros((H, W_), np.uint8); cv2.fillPoly(m, [np.round((np.array(ConvexHull(np.array(q)).points[ConvexHull(np.array(q)).vertices]))*PX).astype(np.int32)], 255); x, y, w, h = cv2.boundingRect(m); p = int(1.4*PX); sl = np.s_[max(0, y-p):y+h+p, max(0, x-p):x+w+p]; b = cv2.GaussianBlur(np.roll(np.roll(m[sl], 5, 0), 7, 1).astype(np.float32)/255, (0, 0), .20*PX); dark[sl] = np.maximum(dark[sl], b*k)
    base *= (1-.62*np.clip(dark*1.25, 0, 1.15))[..., None]; w = np.zeros((H, W_), np.float32); wob = 1+.42*(hill(.8, 12)-.5)+.2*(hill(.3, 13)-.5)
    for x, y, z, size in flames:                                          # y is Blender's
        d = np.hypot(X-x, (Y+y)*1.12)*wob; k = min(1.25, size)*(.8 if z > 1.5 else 1.0); w = np.maximum(w, k*(.80*np.exp(-(d/1.35)**2)+.36*np.exp(-(d/3.0)**2)))
    w *= 1-.55*np.clip(dark, 0, 1); base = base*(1+w[..., None]*np.array([1.05, .42, .08]))+w[..., None]*np.array([.060, .018, .002]); glow = np.exp(-far/.34)*sm(.40, .62, hill(1.3, 14))*(1-f); base += glow[..., None]*np.array([.085, .022, .004])
    base[~has] = (.075, .052, .046); fill = cv2.dilate((base*has[..., None]).astype(np.float32), np.ones((5, 5))); base = np.where(has[..., None], base, np.where(fill > 0, fill, base)); base += (r.random((H, W_, 1))-.5)*.010; os.makedirs(os.path.join(OUT, "hell"), exist_ok=True); cv2.imwrite(os.path.join(OUT, "hell/floor.png"), (np.clip(base, 0, 1)*255+r.random((H, W_, 1))).astype(np.uint8)[..., ::-1])
paint()

if "--paint" in sys.argv: print("OK painted %.0fs" % (time.time()-T0)); sys.exit()
# ---------------------------------------------------------------- out
for (k_, i, j), I in inks.items(): I.build(f"{k_}_{i}_{j}")
for i, f in enumerate(colliders): f = np.array(f); h = f[ConvexHull(f).vertices]; n = len(h); me = bpy.data.meshes.new("c"); me.from_pydata([(x, y, z) for z in (-.5, 3) for x, y in h], [], [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)]+[[n-1-k for k in range(n)], [n+k for k in range(n)]]); bpy.context.collection.objects.link(bpy.data.objects.new(f"Solid{i:03d}-convcolonly", me))
inkkit.export(os.path.join(OUT, "models/hell.glb"))
Q = 4; w, h = W*Q, D*Q; X, Z = np.meshgrid((np.arange(w)+.5)/Q, (np.arange(h)+.5)/Q); pts = shapely.points(X, Z); shapely.prepare(walk); d = shapely.distance(walk.boundary, pts)*np.where(shapely.contains(walk, pts), 1, -1); enc = np.clip(d*32+128, 0, 255).astype(np.uint8)
low = unary_union([g for g in low_feet if g.is_valid]+[under.buffer(.1)]); m = np.zeros((D*16, W*16), np.uint8)
for g in getattr(low, "geoms", [low]): cv2.fillPoly(m, [np.round(np.array(g.exterior.coords)*16).astype(np.int32)], 255)
near_ = np.clip(cv2.distanceTransform((m == 0).astype(np.uint8), cv2.DIST_L2, 5)/16/6*255, 0, 255).astype(np.uint8); near_ = cv2.resize(near_, (W*8, D*8), interpolation=cv2.INTER_AREA); cv2.imwrite(os.path.join(OUT, "hell/shore.png"), near_)          # how far the fire is from the next stone: it burns brightest there
json.dump({"size": P.SIZE, "at": P.AT, "q": Q, "edge": base64.b64encode(enc.tobytes()).decode(), "lava": LAVA, "flames": [[round(x, 2), round(z, 2), round(-y, 2), s] for x, y, z, s in flames if z > .3], "lamps": lamps, "eyes": eyes, "mark": P.MARK, "solid": [[[round(x, 2), round(-y, 2)] for x, y in np.array(c)[ConvexHull(np.array(c)).vertices]] for c in colliders]}, open(os.path.join(OUT, "models/hell.json"), "w"))
import fogmap; fogmap.hell(OUT)          # the fog on the ground
from PIL import Image, ImageDraw          # the chart, 5 pixels to a unit
s = 15; im = Image.new("RGBA", (W*s, D*s)); at = lambda g: [(x*s, y*s) for x, y in g.coords]
for grow, col in ((.95, "#0d0b0a"), (.60, "#d9a07c"), (.14, "#0d0b0a"), (-.10, "#6b5148")):
    g = walk.buffer(grow); mk = Image.new("L", im.size); M = ImageDraw.Draw(mk)
    for q in getattr(g, "geoms", [g]):
        M.polygon(at(q.exterior), fill=255)
        for hole in q.interiors: M.polygon(at(hole), fill=0)
    im.paste(Image.new("RGBA", im.size, col), mask=mk)
im.resize((W*5, D*5), Image.LANCZOS).save(os.path.join(OUT, "ui/map_hell.png"))
print("OK hell slabs", len(slabs), "steps", len(steps), "pieces", len(parts), [round(g.area) for g in parts], "holes", sum(len(g.interiors) for g in parts), "colliders", len(colliders), "tris", sum(len(f)-2 for I in inks.values() for f in I.F), "%.0fs" % (time.time()-T0))
count = {}
for (k, i, j), I in inks.items():
    for f, m in zip(I.F, I.M): count[(k, inkkit.MATS[m])] = count.get((k, inkkit.MATS[m]), 0)+len(f)-2
print("OK tris by kind", count)
