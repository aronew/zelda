"""Your own grave: the stone with one name and five dates, the heap of earth on it, and the hole that is there afterwards.
python art/blender/build_grave.py -> assets/models/grave.glb: Headstone, Mound, Pit, Clod0-3. The grave lies along the way you look, its head away from the camera; the middle of the pit is nought."""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import numpy as np, inkkit, hellkit; from hellkit import *
inkkit.CAM = Vector(VIEW); inkkit.reset(); inkkit.STEP[0] = .2
hellkit.GLOW[0] = np.array([.30, 1.02, 1.30]); hellkit.BELOW[0] = np.array([1.10, .16, .20]); hellkit.COOLER[0] = np.array([.97, .94, 1.10]); cool[0] = lambda x, y: np.ones(np.shape(x)); flames.append((-1.75, 1.15, .75, 1.0))
hx = lambda h: np.array(hexc(h)); ST, SO, SOL = hexc("#6a666c"), hexc("#4a3a36"), hexc("#54434a")
def block(I, at, size, c, yaw=0.0, back=0.0, side=0.0, seed=None, **kw): a = {k: kw.pop(k) for k in ("chops", "chop", "taper", "tilt", "top") if k in kw}; V, F = hewn(size, R.randrange(10**6) if seed is None else seed, **{"chops": 4, "chop": .2, **a}); V = place(V, at, yaw, back, side); solid(I, V, F, c, **kw); return V
# ---- the stone: broad, tall, a cross cut out above it, and a face big enough to read
I = Stone(1); block(I, (0, 0, -.1), (2.15, 1.0, .46), shade(ST, .86), chops=4, chop=.14, tilt=.03, foot=.3, line=.02); block(I, (.02, .02, .33), (1.78, .74, .20), shade(ST, 1.0), chops=3, chop=.12, tilt=.03)
back = .16; X = lambda p: place(np.atleast_2d(p), (0, .04, .50), .03, back, .025); w, h, d = 1.42, 1.62, .34
o = [(-w/2, 0), (-w/2*1.02, h*.70)]+[(-math.cos(a)*w/2*1.02, h*.70+math.sin(a)*h*.24) for a in [k*math.pi/10 for k in range(1, 10)]]+[(w/2*1.02, h*.70), (w/2, 0)]; o = [(u+R.uniform(-.014, .014), v+(R.uniform(-.014, .014) if v else 0)) for u, v in o]; n = len(o)
V = X(np.array([(u, s, v) for s in (-d/2, d/2) for u, v in o])); F = [list(range(n)), list(range(2*n-1, n-1, -1))]+[[(k+1) % n, k, n+k, n+(k+1) % n] for k in range(n)]; F = [f if face_normal(V, f)@(V[f].mean(0)-V.mean(0)) > 0 else f[::-1] for f in F]; solid(I, V, F, ST, .046, .020, .5)
q = [(u*.86, v*.90+.055) for u, v in o]; V2 = X(np.array([(u, -d/2-.004, v) for u, v in q])); I.lay(V2, [list(range(n)) if face_normal(V2, range(n))[1] < 0 else list(range(n))[::-1]], lit(V2, np.tile(norm((0, -1, .16)), (n, 1)), shade(ST, 1.16))); I.stroke([V2[k] for k in list(range(n))+[0]], .018, .004, .04)
for u0, v0, u1, v1, a in ((0, 0, 0, .86, .13), (-.30, .52, .30, .56, .12)):          # the cross on top of it, leaning a little
    p, r = np.array([u0*1.0, 0, h*.90+v0]), np.array([u1, 0, h*.90+v1]); V = [];
    for e, g in ((p, a), (r, a*1.12)):
        t = norm(r-p); s = np.array([t[2], 0, -t[0]]); V += [e-s*g-(0, .11, 0), e+s*g-(0, .11, 0), e+s*g+(0, .11, 0), e-s*g+(0, .11, 0)]
    solid(I, X(np.array(V)), [f if face_normal(X(np.array(V)), f)@(X(np.array(V))[f].mean(0)-X(np.array(V)).mean(0)) > 0 else f[::-1] for f in ([0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7])], shade(ST, 1.02), .040, .018, .4)
for k in range(9): u = -w*.44+k*.07; I.stroke([X((u, -d/2-.012, .12))[0], X((u+.13, -d/2-.012, .34+.03*k))[0]], .010, .004, .5)
I.stroke([X((w*.30, -d/2-.012, h*.88))[0], X((w*.36, -d/2-.012, h*.62))[0], X((w*.27, -d/2-.012, h*.40))[0], X((w*.33, -d/2-.012, h*.20))[0]], .018, .012, .6)
for k in range(9): a = R.uniform(0, 6.28); q = R.uniform(.8, 1.3); block(I, (math.cos(a)*q*1.1, math.sin(a)*q*.55-.2, -.03), (R.uniform(.16, .34), R.uniform(.14, .28), R.uniform(.10, .22)), shade(ST, R.uniform(.7, 1.0)), yaw=R.uniform(0, 3), chops=5, chop=.36, tilt=.16, top=.5, hull=.024, line=.015, glint=.4)
I.build("Headstone")
# ---- earth
def clods(I, n, inside, high, size, r):
    for _ in range(n):
        x, y = r.uniform(-1.5, 1.5), r.uniform(-1.9, 1.9)
        if not inside(x, y): continue
        s = r.uniform(*size); block(I, (x, y, high(x, y)-s*.35), (s, s*r.uniform(.75, 1.05), s*r.uniform(.6, .9)), shade(SO, r.uniform(.85, 1.35)), yaw=r.uniform(0, 3), chops=5, chop=.4, tilt=.2, top=.5, hull=.022, line=.013, glint=.3)
def heap(name, seed, high, inside, edge_, n=26, m=9):
    r = random.Random(seed); I = Stone(seed); V, F = [], []
    for i in range(m+1):
        for k in range(n): a = math.tau*k/n; u = i/m; ex, ey = edge_(a); x, y = ex*u, ey*u; V.append((x, y, high(x, y)*(1 if i < m else 0)+(r.uniform(-.045, .045) if 0 < i < m else -.03 if i == m else 0)))
    F = [[i*n+k, (i+1)*n+k, (i+1)*n+(k+1) % n, i*n+(k+1) % n] for i in range(1, m) for k in range(n)]+[[k+n, (k+1) % n+n, 0] for k in range(n)]; V = np.array(V); F = [f if face_normal(V, f)[2] > 0 else f[::-1] for f in F]; N = corner_normals(V, F); C = lit(V, N, SO)*np.array([[r.uniform(.86, 1.14)] for _ in V]); I.lay(V, F, C, smooth=True); I.stroke([V[m*n+k % n]+(0, 0, .035) for k in range(n+1)], .030, .012, .03)
    clods(I, 120, inside, high, (.10, .26), r); return I
el = lambda rx, ry: (lambda a: (math.copysign(abs(math.cos(a))**.7, math.cos(a))*rx, math.copysign(abs(math.sin(a))**.7, math.sin(a))*ry))
heap("Mound", 5, lambda x, y: .52*max(0, 1-(x/1.02)**2)*max(0, 1-(y/1.62)**2)**.7+.02, lambda x, y: (x/.98)**2+(y/1.55)**2 < 1, el(1.02, 1.62)).build("Mound")
# ---- the hole: a kerb of old stone, black inside, and a red breath at the bottom
I = Stone(9); W_, L_ = .74, 1.36
V = np.array([(x, y, z) for z in (.02, -2.6) for x, y in ((-W_, -L_), (W_, -L_), (W_, L_), (-W_, L_))]); K = np.array([hx("#1a1417")]*4+[hx("#4a1219")]*4); I.lay(V, [[2, 3, 7, 6], [3, 0, 4, 7], [1, 2, 6, 5]], K); I.lay(V[4:], [[0, 1, 2, 3]], np.tile(hx("#5e151b"), (4, 1)))
for k in range(5): z = -.35-.42*k; I.stroke([(-W_+.04, L_-.01, z+.06), (0, L_-.01, z-.02), (W_-.04, L_-.01, z+.05)], .014, .03, .3, color=hexc("#2c2024"))
for x, y, sx, sy in ((-W_-.17, .05, .34, 2.95), (W_+.17, 0, .34, 2.85), (0, L_+.16, 2.05, .32), (-.42, -L_-.16, 1.15, .32)): block(I, (x, y, -.06), (sx, sy, .24), shade(ST, R.uniform(.84, 1.0)), yaw=R.uniform(-.03, .03), side=R.uniform(-.04, .04), chops=4, chop=.16, tilt=.05, hull=.036, line=.018, foot=.2)
block(I, (.72, -L_-.42, -.03), (.62, .34, .2), shade(ST, .95), yaw=.6, side=.14, chops=5, chop=.3, tilt=.08)          # the piece you kicked out
r = random.Random(3)
for e in (-1, 1):
    hi = lambda x, y, e=e: max(0, .36*(1-((x-e*1.42)/.52)**2)*(1-((y+.1)/1.7)**2)); m = 14; V, F = [], []
    for i in range(m+1):
        for j in range(7): x, y = e*1.42+(j/6-.5)*1.02, -1.75+3.3*i/m; V.append((x, y, hi(x, y)+(r.uniform(-.04, .05) if 0 < j < 6 and 0 < i < m else -.03)))
    F = [[i*7+j, i*7+j+1, (i+1)*7+j+1, (i+1)*7+j] for i in range(m) for j in range(6)]; V = np.array(V); N = corner_normals(V, F); I.lay(V, F, lit(V, N, SO)*np.array([[r.uniform(.84, 1.16)] for _ in V]), smooth=True)
    clods(I, 230, lambda x, y, e=e: ((x-e*1.42)/.62)**2+((y+.1)/1.8)**2 < 1, hi, (.09, .28), r)
I.build("Pit")
for k in range(4): I = Stone(20+k); V, F = hewn((.30, .26, .24), 50+k, 6, .45, tilt=.2, top=.6); solid(I, V-(0, 0, .12), F, shade(SO, 1.15), .024, .014, glint=.3); I.build("Clod%d" % k)
inkkit.export(os.path.join(HERE, "../../assets/models/grave.glb")); print("OK grave")
