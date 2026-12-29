"""Paints the courtyard floor: slabs, ink joints, chips, hatching, dirt edges."""
import sys, os, math, random
import numpy as np, cv2
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, "../blender"))
from view import ground
W, H = 4096, 3072; X0, X1, Z0, Z1 = -15, 15, -14, 8.5; PX = W/(X1-X0)
r = random.Random(11); rng = np.random.default_rng(3)
def px(p): return ((p[0]-X0)*PX, (p[1]-Z0)*H/(Z1-Z0))
def pic(x, y): g = ground(x, y); return px((g[0], -g[1]))
def noise(cell, seed):
    g = np.random.default_rng(seed).random((H//cell+3, W//cell+3)).astype('f')
    return cv2.resize(g, (W, H), interpolation=cv2.INTER_CUBIC)
def lin(h): return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], 'f')
fbm = (noise(256, 1)*.5+noise(96, 2)*.3+noise(36, 3)*.2)
img = np.zeros((H, W, 3), 'f'); img[:] = lin("#7b7056")
# slab layout: recursive cuts, slightly off square
slabs = []
def split(q, d=0):
    (a, b, c, e) = q; w = math.dist(a, b); h = math.dist(b, c)
    if (w < 2.7*PX and h < 2.1*PX) or (d > 3 and w < 3.6*PX and h < 2.6*PX and r.random() < .5): slabs.append(q); return
    t, u = r.uniform(.36, .64), 0; u = t+r.uniform(-.05, .05)
    L = lambda p, q, k: (p[0]+(q[0]-p[0])*k, p[1]+(q[1]-p[1])*k)
    if w > h*1.15: m, n = L(a, b, t), L(e, c, u); split((a, m, n, e), d+1); split((m, b, c, n), d+1)
    else: m, n = L(a, e, t), L(b, c, u); split((a, b, n, m), d+1); split((m, n, c, e), d+1)
split((px((X0, Z0)), px((X1, Z0)), px((X1, Z1)), px((X0, Z1))))
ink = np.zeros((H, W), 'f')
def brush(pts, w, gap=0., wob=1.6, taper=.3, a=1.):
    P = []
    for p, q in zip(pts, pts[1:]):
        n = max(1, int(math.dist(p, q)/9)); P += [(p[0]+(q[0]-p[0])*i/n, p[1]+(q[1]-p[1])*i/n) for i in range(n)]
    P.append(pts[-1]); n = len(P); ph = r.uniform(0, 6); dx = dy = 0; on = True; run = 0; segs = []
    for i in range(n-1):
        dx = dx*.8+r.uniform(-wob, wob)*.5; dy = dy*.8+r.uniform(-wob, wob)*.5
        run -= 1
        if run < 0: on = r.random() > gap; run = r.randint(2, 5) if not on else r.randint(8, 30)
        u = i/max(1, n-1); e = min(1, min(u, 1-u)/max(taper, .01)+.12)**.6
        P[i] = (P[i][0]+dx, P[i][1]+dy)
        if on and i: segs.append((P[i-1], P[i], w*e*(1+.4*math.sin(ph+i*.16)+r.uniform(-.2, .2))))
    layer = ink
    for p, q, t in segs:
        d = max(1e-3, math.dist(p, q)); nx, ny = -(q[1]-p[1])/d*t/2, (q[0]-p[0])/d*t/2; ex, ey = (q[0]-p[0])/d*.8, (q[1]-p[1])/d*.8
        poly = np.array([(p[0]+nx-ex, p[1]+ny-ey), (q[0]+nx+ex, q[1]+ny+ey), (q[0]-nx+ex, q[1]-ny+ey), (p[0]-nx-ex, p[1]-ny-ey)])*16
        cv2.fillConvexPoly(layer, poly.round().astype(np.int32), a, cv2.LINE_AA, 4)
for q in slabs:
    poly = np.array(q); tone = 1+r.uniform(-.05, .045); m = np.zeros((H, W), np.uint8)
    x, y, w, h = cv2.boundingRect(poly.astype(np.int32)); x0, y0 = max(0, x), max(0, y)
    sub = img[y0:y+h, x0:x+w]; mm = np.zeros(sub.shape[:2], np.uint8); cv2.fillPoly(mm, [(poly-[x0, y0]).astype(np.int32)], 1)
    sub[mm > 0] *= tone*np.array([1, 1+r.uniform(-.012, .012), 1+r.uniform(-.03, .02)], 'f')
    a, b, c, d = q
    for p, s in ((a, b), (b, c)): brush([p, s], r.uniform(2.9, 4.7), .14, 1.8, .06)
    cen = poly.mean(0); L = lambda p, s, k: (p[0]+(s[0]-p[0])*k, p[1]+(s[1]-p[1])*k)
    sx, sy = math.dist(a, b), math.dist(b, c)
    cor = [(a, b, d), (b, a, c), (c, d, b), (d, c, a)]
    if r.random() < .38:       # bevelled corner with a double line
        p, s, t = r.choice(cor); k = r.uniform(.25, .5); m1, m2 = L(p, s, k*sy/sx if sx > sy else k), L(p, t, k)
        brush([m1, m2], 3.2, .16); brush([L(m1, cen, .07), L(m2, cen, .07)], 2.2, .3)
    for _ in range(r.choice((0, 1, 1, 2))):       # chipped corner
        p, s, t = r.choice(cor); k = r.uniform(12, 34); brush([L(p, s, k/sx), L(L(p, s, k/sx*.7), L(p, t, k/sy*.7), .5), L(p, t, k/sy)], 3.2, 0, 1)
    for _ in range(r.choice((0, 1, 1))):          # chips on the joints
        p, s, _t = r.choice(cor); m1 = L(p, s, r.uniform(.2, .8)); v = r.uniform(12, 26); brush([(m1[0]-v, m1[1]), (m1[0]+r.uniform(-6, 6), m1[1]+r.choice((-1, 1))*v*.8), (m1[0]+v, m1[1])], 3, 0, 1)
    for _ in range(r.choice((0, 1, 1, 1, 2))):      # hatching, always the same hand direction
        p, s, t = r.choice(cor); o = L(L(p, cen, .32), (cen[0]+r.uniform(-60, 60), cen[1]), .2); n = r.randint(3, 7); l = r.uniform(45, 120); an = math.radians(r.uniform(47, 56))
        for k in range(n):
            ll = l*r.uniform(.55, 1.15); q0 = (o[0]+k*r.uniform(13, 18), o[1]+r.uniform(-16, 16)); vx, vy = math.cos(an)*ll/2, -math.sin(an)*ll/2
            brush([(q0[0]-vx, q0[1]-vy), (q0[0]+vx, q0[1]+vy)], r.uniform(1.4, 2.3), .14, .7, .5, .9)
    if r.random() < .33:       # long wandering crack
        p, s, t = r.choice(cor); k = L(p, s, r.uniform(.3, .7)); e = L(cen, t, r.uniform(-.2, .8)); mid = [(L(k, e, u)[0]+r.uniform(-16, 16), L(k, e, u)[1]+r.uniform(-16, 16)) for u in (.3, .6)]
        brush([k, *mid, e], 2.6, .14, 1.6, .7)
    for _ in range(r.randint(1, 4)):
        o = (cen[0]+r.uniform(-.35, .35)*sx, cen[1]+r.uniform(-.35, .35)*sy)
        for _ in range(r.randint(1, 3)): v = (o[0]+r.uniform(-12, 12), o[1]+r.uniform(-9, 9)); brush([v, (v[0]+r.uniform(-7, 7), v[1]+r.uniform(-5, 5))], 3, 0, .5)
# washes: soft watercolour shifts plus a few hard-edged darker stains
img *= (0.93+.16*(fbm-.5)*1.6+.05)[..., None]
stain = noise(150, 9)*.7+noise(40, 10)*.3; img *= (1-.07*np.clip((stain-.62)*40, 0, 1))[..., None]
img *= (1+.02*(rng.random((H, W)).astype('f')-.5))[..., None]
# earth outside the paving
pave = [(505,250),(560,190),(690,178),(725,176),(870,176),(960,190),(1230,186),(1330,205),(1385,330),(1450,400),(1560,520),(1640,650),(1720,800),(1760,990),(1700,1060),(300,1060),(235,900),(200,760),(250,640),(262,470),(400,375),(500,320)]
mask = np.zeros((H, W), 'f'); cv2.fillPoly(mask, [np.array([pic(*p) for p in pave]).astype(np.int32)], 1.)
soft = cv2.GaussianBlur(mask, (0, 0), 34)+(noise(60, 21)-.5)*.32+(noise(22, 22)-.5)*.16; m = np.clip((soft-.5)*30, 0, 1)
earth = np.zeros_like(img); earth[:] = lin("#554b3d"); earth *= (.8+.4*fbm)[..., None]
patch = np.clip((noise(90, 31)*.7+noise(30, 32)*.3-.55)*35, 0, 1); earth *= (1-.16*patch)[..., None]
path = np.zeros((H, W), 'f'); cv2.fillPoly(path, [np.array([pic(*p) for p in [(735,180),(868,180),(862,60),(850,-60),(870,-230),(720,-230),(735,-60),(722,60)]]).astype(np.int32)], 1.)
path = np.clip((cv2.GaussianBlur(path, (0, 0), 22)+(noise(40, 41)-.5)*.4-.5)*25, 0, 1)[..., None]; earth = earth*(1-path)+lin("#7a6a5c")*(.85+.3*fbm)[..., None]*path
rim = np.exp(-((soft-.5)/.045)**2)*(noise(18, 51) > .42); ink_e = np.zeros((H, W), 'f'); layer = ink; ink = ink_e
for _ in range(1500):
    p = (r.uniform(0, W), r.uniform(0, H)); an = math.radians(r.uniform(40, 75)); l = r.uniform(10, 34); brush([p, (p[0]+math.cos(an)*l, p[1]-math.sin(an)*l)], 2.4, 0, .8, .6, .6)
ink = layer*m+ink_e*(1-m); ink = np.maximum(ink, rim*.75)
ao = cv2.GaussianBlur(mask, (0, 0), 70); img = img*m[..., None]+earth*(1-m[..., None]); img *= (.80+.20*np.clip(ao*1.5, 0, 1))[..., None]
img = img*(1-ink[..., None])+lin("#14110e")*ink[..., None]
cv2.imwrite(os.path.join(H_, "../../assets/textures/ground.png"), np.clip(img, 0, 255).astype(np.uint8)[..., ::-1])
print("slabs", len(slabs))
