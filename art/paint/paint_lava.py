"""The river of fire under Hell, painted once and then only pushed about by shaders/lava.gdshader: broad calm washes of red and orange, a few bright veins, a few plates of crust. After the maker's picture.
python art/paint/paint_lava.py   ->  assets/hell/lava.png   (16 x 16 units, meets itself on all sides)"""
import os, numpy as np, cv2
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/hell/lava.png"); N, U = 1024, 16.0; rng = np.random.default_rng(5)
hx = lambda h: np.array([int(h[i:i+2], 16) for i in (1, 3, 5)], float)/255
def noise(c, cy=None, seed=0):
    """Soft and periodic, c hills across and cy down."""
    cy = cy or c; g = np.random.default_rng(seed).random((cy, c)); p = 3; g = np.pad(g, p, mode="wrap"); s = cv2.resize(g, ((c+2*p)*N//c, (cy+2*p)*N//cy), interpolation=cv2.INTER_CUBIC); return np.clip(s[p*N//cy:p*N//cy+N, p*N//c:p*N//c+N], 0, 1)
fbm = lambda c, cy, s: noise(c, cy, s)*.55+noise(c*2, cy*2, s+1)*.28+noise(c*4, cy*4, s+2)*.17
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
Y, X = np.mgrid[0:N, 0:N].astype(float)/N*U
wx, wy = (fbm(5, 5, 11)-.5)*2.6+(noise(16, 16, 91)-.5)*.5, (fbm(5, 5, 21)-.5)*1.7+(noise(16, 16, 92)-.5)*.35
def cells(n, sx, seed, wrap=1.0):
    """The two nearest of n points, seen from every pixel: plates that are wider than deep."""
    r = np.random.default_rng(seed); q = r.random((n, 2))*U
    for _ in range(14):                                                 # push them apart
        d = q[:, None]-q[None]; d -= np.round(d/U)*U; d[..., 1] *= sx; l = np.hypot(d[..., 0], d[..., 1])+np.eye(n)*99; f = np.clip(U*1.2/np.sqrt(n)-l, 0, None)[..., None]*d/l[..., None]; f[..., 1] /= sx; q = (q+f.sum(1)*.16) % U
    a, b, k = np.full((N, N), 1e9), np.full((N, N), 1e9), np.zeros((N, N), int)
    for i, (x, y) in enumerate(q):
        dx = X+wx*wrap-x; dy = Y+wy*wrap-y; dx -= np.round(dx/U)*U; dy -= np.round(dy/U)*U; d = np.hypot(dx, dy*sx); m = d < a; b = np.where(m, a, np.minimum(b, d)); k = np.where(m, i, k); a = np.where(m, d, a)
    return a, b, k
K = 60; a, b, k = cells(K, 1.30, 3); net = (b-a)*.5                     # nought on the line between two plates
from scipy.ndimage import gaussian_filter
soft = lambda m, s: gaussian_filter(m.astype(float), s, mode="wrap")
where = fbm(4, 4, 41)*.7+noise(9, 9, 42)*.3                              # the bright web is only here and there, and wide in some places and thin in others
wide = np.clip((.015+.165*sm(.38, .66, where))*(.45+1.1*noise(13, 13, 43)), 0, 1)
def web(k):                                                              # what is left between plates with round corners: broad where three of them meet
    return sm(.44, .56, soft(net < wide*k, 9))
heat = .40+.40*(fbm(4, 8, 51)-.5)*2+.20*(noise(11, 34, 61)-.5)+.07*(noise(18, 90, 71)-.5)*2          # the hand goes left and right
def washes(h, n, soft):                                                   # flat washes with a soft edge
    v = h*n; f = np.floor(v); return (f+sm(.5-soft, .5+soft, v-f))/n
h = washes(np.clip(heat, 0, 1), 5, .12); stops = [(0, "#8a2f18"), (.2, "#a03a1a"), (.4, "#b7441d"), (.6, "#c94f20"), (.8, "#d65e25"), (1, "#e2752b")]
img = np.stack([np.interp(h, [s for s, _ in stops], [hx(c)[i] for _, c in stops]) for i in range(3)], -1)
def lay(col, m): global img; img = img*(1-m[..., None])+np.asarray(col)*m[..., None]
r = np.random.default_rng(12); chosen = r.random(K) < .36; rough = (noise(30, 40, 81)-.5)*.10; size = r.uniform(.0, .14, K)[k]
plate = np.where(chosen[k], net+rough-size, -1); tone = r.uniform(.90, 1.10, K)[k][..., None]; blot = sm(.45, .72, noise(16, 26, 83))[..., None]
for lo, s_, c in ((.150, 8, "#a33c1c"), (.200, 7, "#7f3420")): lay(hx(c), sm(.44, .56, soft(plate > lo, s_)))
m = sm(.44, .56, soft(plate > .245, 6))[..., None]; img = img*(1-m)+(hx("#552b23")*(1-.6*blot)+hx("#6b382b")*.6*blot)*tone*m
lay(hx("#d8662a"), web(1.55)*.85); lay(hx("#ee9033"), web(1.0)); lay(hx("#fab744"), web(.52)); lay(hx("#ffd060"), web(.22)*.8)
holes = web(1.0)*sm(.66, .72, noise(26, 38, 121))*sm(.10, .20, wide); lay(hx("#b9491f"), holes)          # and it is full of small holes
vein = web(1.2)
def spots(n, lo, hi, flat, cols, edge, seed, near=None):
    """Small round things swimming in it."""
    r = np.random.default_rng(seed)
    for _ in range(n):
        for _ in range(30):
            x, y = r.random(2)*U
            if near is None or near[int(y/U*N) % N, int(x/U*N) % N] > .5: break
        rx = r.uniform(lo, hi); ry = rx*r.uniform(*flat); a_ = r.uniform(-.25, .25); w = int((rx+.4)/U*N)+2; iy, ix = np.mgrid[-w:w, -w:w]; px, py = ix/N*U, iy/N*U; u, v = px*np.cos(a_)+py*np.sin(a_), py*np.cos(a_)-px*np.sin(a_); t = np.arctan2(v/ry, u/rx); f = 1+.10*np.sin(3*t+r.uniform(0, 6))+.07*np.sin(5*t+r.uniform(0, 6)); d = np.hypot(u/rx, v/ry)/f
        J, I = (iy+int(y/U*N)) % N, (ix+int(x/U*N)) % N; c = hx(cols[r.integers(len(cols))])
        if edge: m = sm(1.34, 1.10, d)[..., None]*.8; img[J, I] = img[J, I]*(1-m)+hx(edge)*m
        m = sm(1.03, .90, d)[..., None]; img[J, I] = img[J, I]*(1-m)+c*m
spots(46, .07, .22, (.42, .62), ["#8c3a20", "#7a3421", "#a5441f"], None, 101, vein); spots(22, .20, .46, (.40, .55), ["#a5401d", "#9c3b1c"], None, 102, 1-vein)
spots(130, .04, .20, (.22, .42), ["#ee8b36", "#f3a243", "#e67c2f"], None, 103, 1-vein)
img *= (1+.05*(noise(20, 110, 111)-.5)*2+.03*(noise(120, 120, 112)-.5)*2)[..., None]; cv2.imwrite(OUT, (np.clip(img, 0, 1)*255+rng.random(img.shape)).astype(np.uint8)[..., ::-1]); print("OK lava")
