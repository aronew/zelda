"""What the graveyard is full of: headstones, posts, crosses, obelisks, tombs, urns, chains, thorns. Each is modelled once and set down hundreds of times (build_yard.py), so each is one piece with one material: stone, outline and ink lines together, told apart in shaders/stone.gdshader by the second number of their UV.
python art/blender/build_stones.py -> assets/models/stones.glb. The foot is at nought, the face looks at the camera."""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE]
import numpy as np, inkkit, hellkit; from hellkit import *
inkkit.CAM = Vector(VIEW); inkkit.MATS += ["stone"]; inkkit.reset(); inkkit.STEP[0] = .24
hellkit.COOLER[0] = np.array([.97, .94, 1.10]); cool[0] = lambda x, y: np.ones(np.shape(x)); shore[0] = lambda x, y: np.full(np.shape(x), 99.0)
hx = lambda h: np.array(hexc(h)); ST, OLD, DK, MOSS, WOOD, RAG, THORN = hexc("#6a666c"), hexc("#625c60"), hexc("#48444c"), hexc("#4b4a35"), hexc("#4a3a38"), hexc("#2a2228"), hexc("#3a1d22")
KIND = {"rock": .5, "toon": .5, "hull": 0.0, "ink": 1.0, "glow": .25}                 # as Blender counts, upside down in the game
def finish(I, name):
    """All in one: the corner colours stay, the second number of the UV says what it is."""
    me = bpy.data.meshes.new(name); me.from_pydata(I.V, [], I.F); me.materials.append(bpy.data.materials["stone"]); me.polygons.foreach_set("use_smooth", I.S); lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv)
    of = np.concatenate([np.full(len(f), KIND[inkkit.MATS[m]]) for f, m in zip(I.F, I.M)]); uv = np.array(I.UV, 'f')[lv]; uv[:, 1] = of; uv[of != 1.0, 0] = .5
    for nm, src in (("UVMap", uv), ("UV2", np.array(I.UV2, 'f')[lv])): l = me.uv_layers.new(name=nm); l.data.foreach_set("uv", np.asarray(src, 'f').ravel())
    col = np.concatenate([c if isinstance(c, np.ndarray) and c.ndim == 2 else np.tile(np.asarray(c, float), (len(f), 1)) for c, f in zip(I.C, I.F)]); ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set("color", np.c_[col, np.ones(len(col))].astype('f').ravel()); me.color_attributes.active_color = ca
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
def block(I, at, size, c=ST, yaw=0.0, back=0.0, side=0.0, **kw): a = {k: kw.pop(k) for k in ("chops", "chop", "taper", "tilt", "top") if k in kw}; V, F = hewn(size, R.randrange(10**6), **{"chops": 3, "chop": .16, "tilt": .03, **a}); V = place(V, at, yaw, back, side); solid(I, V, F, c, **{"foot": .30, **kw}); return V
def moss(I, V, y, c=MOSS):
    """A patch of something green that has been growing there for a long time: V, an outline on the face."""
    V = np.asarray(V, float); I.lay(V, [list(range(len(V)))], np.tile(np.asarray(c)*y, (len(V), 1)))
def outline(kind, w, h, r):
    e = lambda: r.uniform(-.018, .018)*w
    if kind == "round": n = 9; q = [(-w/2, 0), (-w/2, h-w*.42)]+[(-math.cos(a)*w/2, h-w*.42+math.sin(a)*w*.42) for a in [k*math.pi/n for k in range(1, n)]]+[(w/2, h-w*.42), (w/2, 0)]
    if kind == "low": n = 9; q = [(-w/2, 0), (-w/2, h*.62)]+[(-math.cos(a)*w/2, h*.62+math.sin(a)*h*.38) for a in [k*math.pi/n for k in range(1, n)]]+[(w/2, h*.62), (w/2, 0)]
    if kind == "gothic": q = [(-w/2, 0), (-w/2, h*.66), (-w*.40, h*.80), (-w*.22, h*.92), (0, h), (w*.22, h*.92), (w*.40, h*.80), (w/2, h*.66), (w/2, 0)]
    if kind == "shoulder": q = [(-w/2, 0), (-w/2, h*.72), (-w*.36, h*.72), (-w*.34, h*.80), (-w*.24, h*.93), (0, h), (w*.24, h*.93), (w*.34, h*.80), (w*.36, h*.72), (w/2, h*.72), (w/2, 0)]
    if kind == "square": q = [(-w/2, 0), (-w/2, h*.97), (-w*.30, h), (w*.18, h*.985), (w*.26, h*.90), (w*.40, h*.86), (w/2, h*.76), (w/2, 0)]
    if kind == "slant": q = [(-w/2, 0), (-w/2, h*.86), (-w*.20, h*.97), (w*.30, h), (w/2, h*.95), (w/2, 0)]
    if kind == "broken": q = [(-w/2, 0), (-w/2, h*.92), (-w*.28, h), (-w*.10, h*.80), (w*.08, h*.86), (w*.22, h*.62), (w*.38, h*.66), (w/2, h*.44), (w/2, 0)]
    return [(u+(e() if v else 0), v+(e() if v else 0)) for u, v in q]
def slab(I, kind, w, h, d, c, seed, at=(0, 0, 0), yaw=0.0, back=.05, side=0.0, panel=.0, green=0, cracks=1, base=0.0):
    """A headstone: an outline, thick, with its face worn smooth."""
    r = random.Random(seed); X = lambda p: place(np.atleast_2d(np.asarray(p, float)), np.array(at)+(0, 0, base), yaw, back, side); o = outline(kind, w, h, r); n = len(o); V = np.array([(u*(1 if s < 0 else .97), s, v*(1 if s < 0 else .985)) for s in (-d/2, d/2) for u, v in o]); F = [list(range(n)), list(range(2*n-1, n-1, -1))]+[[(k+1) % n, k, n+k, n+(k+1) % n] for k in range(n-1)]; W = X(V); F = [f if face_normal(V, f)@(V[f].mean(0)-V.mean(0)) > 0 else f[::-1] for f in F]
    solid(I, W, F, [shade(c, 1.0)]+[shade(c, .8)]+[shade(c, 1.16)]*(n-1), .040, .020, .4, .05, .9, foot=.42)
    f = -d/2-.006; m = np.array([0, 0, h*.45])
    if panel: q = [(u*panel, f, (v-h*.45)*panel+h*.47) for u, v in o]; Q = X(q); I.lay(Q, [list(range(n))], lit(Q, np.tile(norm((0, -1, .1)), (n, 1)), shade(c, .82))*(1-.36*np.exp(-Q[:, 2]/.30))[:, None]); I.stroke([Q[k] for k in list(range(n))+[0]], .015, .005, .04, gap=.08); [I.stroke([X((u*panel, f-.004, (v-h*.45)*panel+h*.47))[0]+(.012, 0, -.016) for u, v in o[1:max(3, n//2)]], .010, .004, .3, color=tuple(np.clip(np.array(c)*1.35, 0, 1)))]
    for k in range(3 if panel and h > 1.0 else 0): v = h*(.62-.13*k); I.stroke([X((-w*.24, f-.01, v+r.uniform(-.01, .01)))[0], X((0, f-.01, v))[0], X((w*r.uniform(.05, .24), f-.01, v+r.uniform(-.01, .01)))[0]], .014, .012, .3, gap=.25)
    for k in range(cracks):
        u, v = r.uniform(-.3, .3)*w, h*r.uniform(.60, .95); q = [(u, f-.012, v)]
        for _ in range(r.randint(3, 5)): u += r.uniform(-.16, .16)*w; v -= h*r.uniform(.07, .16); q.append((min(w*.46, max(-w*.46, u)), f-.012, v))
        I.stroke([X(p)[0] for p in q], .020, .012, .7)
    for _ in range(r.randint(2, 4)):                                       # the pen, in the shade
        u, v = r.uniform(.05, .30)*w, h*r.uniform(.12, .5)
        for j in range(r.randint(3, 5)): I.stroke([X((u+j*.045, f-.01, v))[0], X((u+j*.045+.08, f-.01, v+h*.10))[0]], .008, .004, .5)
    if green:
        a = r.uniform(-.30, .10)*w; top_ = [(a+w*u, f-.008, h*max(.04, v*(1+r.uniform(-.35, .35)))) for u, v in ((-.24, .05), (-.19, .11), (-.14, .13), (-.08, .22), (-.02, .19), (.05, .25), (.11, .14), (.17, .17), (.24, .10), (.31, .05))]; g = [(a-w*.27, f-.008, .02), *top_, (a+w*.34, f-.008, .02)]; g = [(min(w*.48, max(-w*.48, u)), s, v) for u, s, v in g]; Q = X(g); moss(I, Q if face_normal(Q, range(len(Q)))[1] < 0 else Q[::-1], .85)
    return X
def bar(I, a, b, w, d, c=ST, flare=1.12, **kw):
    """One arm of a cross: square in section, a little wider at its end."""
    a, b = np.asarray(a, float), np.asarray(b, float); t = norm(b-a); s = norm(np.cross(t, (0, 1, 0))); q = np.array([0, 1.0, 0]); V = []
    for p, k in ((a, 1.0), (b, flare)): V += [p-s*w/2*k-q*d/2, p+s*w/2*k-q*d/2, p+s*w/2*k+q*d/2, p-s*w/2*k+q*d/2]
    V = np.array(V)+np.array([[R.uniform(-.012, .012) for _ in range(3)] for _ in V]); m = V.mean(0); F = [f if face_normal(V, f)@(V[f].mean(0)-m) > 0 else f[::-1] for f in ([0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7])]; solid(I, V, F, c, **{"hull": .036, "line": .018, "edge": .4, "glint": .9, "vary": .06, **kw})
def rag(I, a, b, n=4, long=.55):
    """What is left of a cloth that hung there."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    for k in range(n):
        u = (k+R.uniform(.1, .9))/n; p = a*(1-u)+b*u; l = long*R.uniform(.4, 1.15); w = R.uniform(.04, .11); s = norm(b-a)*w; V = np.array([p-s, p+s, p+s*.7+(R.uniform(-.05, .05), -.02, -l*.6), p+(R.uniform(-.06, .06), -.02, -l), p-s*.8+(R.uniform(-.05, .05), -.01, -l*.55)]); f = [0, 4, 3, 2, 1]; f = f if face_normal(V, f)[1] < 0 else f[::-1]; I.lay(V, [f], np.tile(np.array(RAG)*R.uniform(.8, 1.3), (5, 1))); I.stroke([V[0], V[4], V[3], V[2], V[1]], .018, .008, .1)
def plinth(I, w, d, h, c=ST, steps=1, panel=True):
    """What the big ones stand on."""
    z = -.05
    for k in range(steps): s = 1+.16*(steps-k); block(I, (0, 0, z), (w*s, d*s, .20+.05), shade(c, .92), chops=3, chop=.10, line=.020); z += .20
    block(I, (0, 0, z), (w, d, h-z-.16), c, chops=2, chop=.07, tilt=.015, line=.022, hull=.044); block(I, (0, 0, h-.18), (w*1.14, d*1.14, .18), shade(c, 1.10), chops=3, chop=.10, tilt=.02, line=.020)
    if panel:
        x0, x1, z0, z1, y = -w*.36, w*.36, z+(h-z)*.14, z+(h-z)*.66, -d/2-.022; Q = np.array([(x0, y, z0), (x1, y, z0), (x1, y, z1-.06), (x1-.08, y, z1), (x0+.08, y, z1), (x0, y, z1-.06)]); I.lay(Q, [list(range(6))], lit(Q, np.tile((0, -1.0, 0), (6, 1)), shade(c, .74))); I.stroke(list(Q)+[Q[0]], .020, .005, .04); [I.stroke([(x0+.10, y-.01, z1-.12-.13*k), (0, y-.01, z1-.125-.13*k), (x1*R.uniform(.2, .8), y-.01, z1-.12-.13*k)], .011, .010, .3, gap=.3) for k in range(3) if z1-.2-.13*k > z0]; I.stroke([(x0*.3, y-.01, z1), (x0*.1, y-.01, (z0+z1)/2), (x0*.6, y-.01, z0-.1)], .018, .02, .6)
    return h
def urn(I, z, s=1.0, c=hexc("#565059")):
    """Round as a belly, and the fire has made its neck pale. The flame itself is the game's."""
    lathe(I, (0, 0, z), [(.20*s, .0), (.24*s, .05*s), (.17*s, .12*s), (.30*s, .24*s), (.42*s, .44*s), (.43*s, .60*s), (.33*s, .76*s), (.24*s, .84*s), (.25*s, .92*s)], c, 12, .036); lathe(I, (0, 0, z), [(.25*s, .90*s), (.36*s, .95*s), (.38*s, 1.01*s), (.31*s, 1.03*s), (.27*s, .98*s)], hexc("#7fb7c4"), 12, .030)
    n = 12; I.mesh([(math.cos(a)*.29*s, math.sin(a)*.29*s, z+1.0*s) for a in [k*math.tau/n for k in range(n)]], [list(range(n))], hexc("#8ff0ff"), hull=0, mat="glow")
    for h, w in ((.24, .30), (.60, .435)): I.stroke([(math.cos(a)*w*s, math.sin(a)*w*s, z+h*s) for a in [math.pi*(1.05+k*.90/9) for k in range(10)]], .014, .006, .2, gap=.1)
    I.stroke([(.10*s, -.41*s, z+.58*s), (.04*s, -.43*s, z+.44*s), (.13*s, -.38*s, z+.32*s)], .016, .012, .6)
def stones(I, n, r, lo, hi, c=ST):
    for _ in range(n): a = R.uniform(0, 6.28); q = r*math.sqrt(R.random()); s = R.uniform(lo, hi); block(I, (math.cos(a)*q, math.sin(a)*q*.75, -.04), (s, s*R.uniform(.7, 1), s*R.uniform(.5, .85)), shade(c, R.uniform(.72, 1.08)), yaw=R.uniform(0, 3), chops=4, chop=.36, tilt=.16, top=.5, hull=.026, line=.016, glint=.4, foot=.2)
def branch(I, p, d, L, r, lvl, c=THORN, spikes=.55):
    p, d = np.asarray(p, float), norm(d); Q = [p]
    for _ in range(4): d = norm(d+np.array([R.uniform(-1, 1), R.uniform(-.6, .4), R.uniform(-.5, .6)])*.42); Q.append(Q[-1]+d*L/4)
    tube(I, Q, [r*(1-.20*k) for k in range(5)] if lvl else [r*(1-.24*k)+.004 for k in range(5)], c, 5, .018)
    for q in Q[1:4]:
        if R.random() < spikes: e = norm((R.uniform(-1, 1), R.uniform(-.7, .1), R.uniform(-.2, 1))); tube(I, [q, q+e*r*2.2, q+e*r*5.0], [r*.5, r*.28, .004], c, 4, .010, flat=True)
    if lvl:
        for q in (Q[-1], Q[2]): branch(I, q, d+np.array([R.uniform(-1.1, 1.1), R.uniform(-.5, .3), R.uniform(-.4, .7)]), L*R.uniform(.55, .8), r*.62, lvl-1, c, spikes)
def tuft(I, n, h, c):
    """Grass, the way the pen puts it down."""
    for _ in range(n): x, y = R.gauss(0, .20), R.gauss(0, .08); l = h*R.uniform(.5, 1.1); a = R.uniform(-.55, .55); I.stroke([(x, y, -.02), (x+a*l*.35, y, l*.62), (x+a*l, y, l)], .024, .004, .8, color=tuple(np.clip(np.array(c)*R.uniform(.6, 1.35), 0, 1)))

def m_round(I): slab(I, "round", 1.02, 1.52, .34, ST, 1, panel=.80, green=1)
def m_low(I): slab(I, "low", 1.22, 1.08, .36, OLD, 2, panel=.80, back=.10)
def m_gothic(I): slab(I, "gothic", .90, 1.78, .30, ST, 3, panel=.78)
def m_shoulder(I): slab(I, "shoulder", 1.06, 1.48, .32, OLD, 4, panel=.78, green=1, cracks=2)
def m_square(I): slab(I, "square", 1.06, 1.62, .36, ST, 5, cracks=2, green=1, back=.02)
def m_broken(I): slab(I, "broken", 1.08, 1.12, .36, OLD, 6, cracks=1); block(I, (.66, -.42, -.04), (.42, .34, .26), ST, yaw=.6, side=.2, chops=5, chop=.3)
def m_two(I): slab(I, "round", .86, 1.22, .30, OLD, 7, (-.42, .16, 0), .08, .05, -.10); slab(I, "square", .84, 1.40, .30, ST, 8, (.40, -.10, 0), -.05, .02, .09, green=1)
def m_post(I): slab(I, "slant", .50, 2.10, .34, ST, 9, cracks=1, green=1, back=.02)
def m_tall(I): slab(I, "slant", .52, 2.85, .36, OLD, 10, cracks=2, back=.0)
def m_shard(I): slab(I, "gothic", .46, 1.60, .30, DK, 11, cracks=1, back=.0)
def m_cross(I): block(I, (0, 0, -.05), (.74, .56, .34), OLD); bar(I, (0, 0, .22), (0, 0, 1.92), .22, .20); bar(I, (0, 0, 1.36), (-.56, 0, 1.40), .21, .19); bar(I, (0, 0, 1.36), (.56, 0, 1.33), .21, .19)
def m_wood(I): c = WOOD; bar(I, (0, 0, -.05), (.05, 0, 1.74), .13, .11, c, 1.0); bar(I, (-.46, -.07, 1.16), (.44, -.07, 1.34), .12, .09, shade(c, 1.15), 1.0); I.stroke([(.02, -.14, 1.34), (.07, -.14, 1.16)], .02, .01, .1); I.stroke([(-.02, -.14, 1.18), (.10, -.14, 1.30)], .02, .01, .1)
def m_bigcross(I):
    h = plinth(I, 1.35, 1.05, 1.36, ST, 1); bar(I, (0, 0, h-.05), (.02, 0, h+2.62), .40, .34, OLD, .92); a, b = (-1.02, 0, h+1.72), (.98, 0, h+1.80); bar(I, (0, 0, h+1.76), a, .36, .32, OLD, 1.2); bar(I, (0, 0, h+1.76), b, .36, .32, OLD, 1.2); rag(I, (-1.05, -.17, h+1.56), (-.30, -.17, h+1.60), 5, .80); rag(I, (.35, -.17, h+1.62), (1.02, -.17, h+1.62), 4, .62); I.stroke([(-.10, -.18, h+2.4), (.04, -.18, h+1.9), (-.06, -.18, h+1.3), (.06, -.18, h+.7)], .024, .02, .6)
def m_leancross(I):
    h = plinth(I, 1.60, 1.15, 1.45, OLD, 1); a = .16; X = lambda u, v: (u*math.cos(a)-v*math.sin(a)*-1, 0, h-.10+v*math.cos(a)+u*math.sin(a)*-1); bar(I, X(0, 0), X(0, 2.75), .46, .38, ST, .86); bar(I, X(0, 1.90), X(-1.12, 2.02), .40, .36, ST, 1.15); bar(I, X(0, 1.90), X(1.04, 1.80), .38, .36, ST, 1.15); rag(I, np.array(X(-1.12, 1.80))-(0, .20, 0), np.array(X(-.34, 1.76))-(0, .20, 0), 5, .85); rag(I, np.array(X(.40, 1.70))-(0, .20, 0), np.array(X(1.02, 1.60))-(0, .20, 0), 4, .7); stones(I, 5, 1.2, .16, .34)
def celtic(I, z, s, c):
    bar(I, (0, 0, z), (0, 0, z+1.90*s), .20*s, .18*s, c, .95); bar(I, (0, 0, z+1.30*s), (-.60*s, 0, z+1.30*s), .20*s, .18*s, c, 1.2); bar(I, (0, 0, z+1.30*s), (.60*s, 0, z+1.30*s), .20*s, .18*s, c, 1.2); n = 16; q = [(math.cos(k*math.tau/n)*.40*s, 0, z+1.30*s+math.sin(k*math.tau/n)*.40*s) for k in range(n)]; tube(I, q, [(.075*s, .055*s)]*n, c, 4, .026, flat=True, closed=True, up=(0, 1, 0))
def m_celtic(I): V = block(I, (0, 0, -.05), (2.05, 1.10, .74), OLD, chops=3, chop=.10, line=.022, hull=.042); block(I, (0, 0, .66), (2.26, 1.28, .17), ST, chops=4, chop=.12, tilt=.02, line=.020); celtic(I, .80, .98, ST); I.stroke([(-.7, -.57, .55), (-.55, -.57, .3), (-.66, -.57, .1)], .02, .02, .5); I.stroke([(-.2, -.60, .72), (.4, -.62, .74)], .016, .01, .4); moss(I, [(.30, -.655, .67), (.95, -.655, .67), (.98, -.655, .80), (.62, -.655, .81), (.36, -.655, .79)], .95)
def m_ring(I): block(I, (0, 0, -.05), (.92, .66, .42), OLD); celtic(I, .34, .92, OLD)
def m_obelisk(I):
    h = plinth(I, 1.62, 1.30, 1.72, ST, 2); block(I, (0, 0, h-.02), (1.18, 1.0, .20), OLD); w0, w1, H = .45, .30, 2.95; V = [(s*w, t*w*.9, h+.16+z) for w, z in ((w0, 0), (w1, H)) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]+[(0, 0, h+.16+H+.46)]; F = [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 8], [5, 6, 8], [6, 7, 8], [7, 4, 8]]; V = place(V, (0, 0, 0), .16); solid(I, V, F, OLD, .044, .024, .3, .06, .9); I.stroke([(-.10, -.40, h+2.7), (.06, -.42, h+2.1), (-.08, -.44, h+1.6), (.10, -.46, h+1.0), (.02, -.47, h+.6)], .022, .02, .5); I.stroke([(.12, -.40, h+2.2), (.20, -.42, h+1.8)], .016, .02, .5)
    for k in range(9): I.stroke([(.18+.028*k, -.40, h+.5+.20*k), (.30+.012*k, -.40, h+.72+.20*k)], .009, .005, .5)
def m_spire(I): block(I, (0, 0, -.05), (.92, .80, .46), OLD); V = [(s*w, t*w*.9, .38+z) for w, z in ((.27, 0), (.18, 1.72)) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]+[(0, 0, 2.42)]; V = place(V, (0, 0, 0), .2); solid(I, V, [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 8], [5, 6, 8], [6, 7, 8], [7, 4, 8]], ST, .040, .020, .3, .06, .9); I.stroke([(-.05, -.24, 1.9), (.05, -.25, 1.4), (-.03, -.26, .9)], .018, .015, .5)
def m_pillar(I): block(I, (0, 0, -.05), (1.42, 1.22, .34), OLD); block(I, (0, 0, .28), (1.10, .96, 2.05), ST, chops=2, chop=.07, tilt=.012, line=.022, hull=.044); block(I, (0, 0, 2.30), (1.36, 1.18, .20), OLD, chops=3, chop=.10); block(I, (.02, 0, 2.48), (1.52, 1.32, .22), shade(ST, 1.08), chops=4, chop=.12); I.stroke([(-.4, -.50, 2.2), (-.18, -.51, 1.7), (-.34, -.51, 1.2), (-.10, -.51, .7)], .022, .02, .6); [I.stroke([(-.55, -.50, z), (.0, -.50, z+.02), (.55, -.50, z-.01)], .014, .008, .3, gap=.2) for z in (.96, 1.62)]; Q = [np.array(p, float) for p in ((.46, -.46, 0), (.30, -.56, .5), (.44, -.56, 1.0), (.20, -.56, 1.5), (.34, -.60, 2.1), (.12, -.68, 2.45))]; tube(I, curve(Q, 3), [.05-.0022*k for k in range(16)], THORN, 5, .016)
def m_tomb(I): block(I, (0, 0, -.05), (2.20, 1.22, .26), OLD); block(I, (0, 0, .18), (1.92, 1.0, .66), ST, chops=2, chop=.07, tilt=.015, line=.020); block(I, (.03, 0, .82), (2.24, 1.26, .20), shade(ST, 1.08), yaw=.05, chops=4, chop=.12, tilt=.02); [I.stroke([(x-.24, -.515, .30), (x+.24, -.515, .30), (x+.24, -.515, .70), (x-.24, -.515, .70), (x-.24, -.515, .30)], .014, .006, .05) for x in (-.55, .08, .66)]; I.stroke([(.2, -.62, 1.03), (.05, -.2, 1.035), (.3, .2, 1.035), (.16, .6, 1.03)], .022, .02, .3)
def m_flat(I): block(I, (0, 0, -.06), (2.15, 1.36, .24), ST, chops=4, chop=.10, tilt=.012, line=.022, foot=.1); q = [(-.88, -.48, .186), (.88, -.48, .186), (.88, .46, .186), (-.88, .46, .186)]; Q = np.array(q); I.lay(Q, [[0, 1, 2, 3]], lit(Q, np.tile((0, 0, 1.0), (4, 1)), shade(ST, .80))); I.stroke(q+[q[0]], .018, .008, .04); I.stroke([(-.3, .46, .19), (-.1, .1, .19), (-.35, -.2, .19), (-.2, -.48, .19)], .020, .02, .4); moss(I, [(.30, -.40, .192), (.80, -.42, .192), (.84, -.02, .192), (.55, .08, .192), (.36, -.12, .192)], 1.0)
def m_open(I):
    """Somebody has climbed out of this one, or somebody is going to be put in."""
    w, l, z = .92, .56, .20
    for x, y, sx, sy in ((0, -l-.14, 2.4, .28), (0, l+.14, 2.4, .28), (-w-.14, 0, .28, 1.2), (w+.14, 0, .28, 1.2)): block(I, (x, y, -.05), (sx, sy, z+.05+R.uniform(-.03, .05)), shade(ST, R.uniform(.88, 1.05)), side=R.uniform(-.02, .02), chops=3, chop=.12, tilt=.03, line=.020, foot=.15)
    V = np.array([(x, y, h) for h in (z-.04, -.85) for x, y in ((-w, -l), (w, -l), (w, l), (-w, l))]); K = np.array([hx("#181014")]*4+[hx("#5c121b")]*4); I.lay(V, [[2, 3, 7, 6], [3, 0, 4, 7], [1, 2, 6, 5]], K); I.lay(V[4:], [[0, 1, 2, 3]], np.array([hx("#8c1a26"), hx("#8c1a26"), hx("#5c121b"), hx("#5c121b")])); [I.stroke([(-w+.05, l-.01, h), (0, l-.01, h-.03), (w-.05, l-.01, h)], .016, .02, .3, color=hexc("#2e1a20")) for h in (-.12, -.38)]
def m_read(I):
    """One that can still be read: broad, pale, with writing on it and a candle on top. The flame is the game's."""
    c = hexc("#8f8a8c"); block(I, (0, .02, -.05), (1.86, .72, .30), OLD, chops=4, chop=.12, line=.020); X = slab(I, "shoulder", 1.50, 1.62, .34, c, 21, panel=.84, cracks=1, back=.03, base=.20); f = -.17-.022
    for k, w in enumerate((.62, .86, .74, .50)):                          # words, from too far off to read them
        x, v = -w/2*1.05, 1.10-.17*k
        while x < w/2: l = R.uniform(.07, .17); I.stroke([X((x, f, v+R.uniform(-.008, .008)))[0], X((x+l*.5, f, v+R.uniform(-.012, .012)))[0], X((x+l, f, v))[0]], .030, .008, .2); x += l+.055
    lathe(I, (.10, .02, 1.78), [(.075, 0), (.080, .03), (.070, .06), (.062, .16), (.050, .17)], hexc("#b9b7a4"), 8, .018)
def masonry(I, x0, x1, z0, z1, y, d, keep, bw=.74, bh=.44, c=ST, hull=.040):
    """A wall laid stone on stone, only where keep(x, z) says so."""
    j = 0; z = z0
    while z < z1:
        x = x0-(bw*.5 if j % 2 else 0)
        while x < x1:
            w = bw*R.uniform(.86, 1.12); m = x+w/2
            if keep(m, z+bh/2): block(I, (m, y+R.uniform(-.035, .035), z), (w*1.02, d*R.uniform(.94, 1.06), bh*1.04), shade(c, R.uniform(.80, 1.10)), yaw=R.uniform(-.03, .03), side=R.uniform(-.02, .02), chops=3, chop=.15, tilt=.03, line=.017, hull=hull, foot=.35 if z < .3 else 0)
            x += w
        z += bh; j += 1
def arch_in(x, z, w, h): """Inside a pointed arch, half width w, high h?"""; k = h-w*1.55; return abs(x) < w and (z < k or math.hypot(abs(x)+w*.75, z-k) < w*1.75)
def m_chapel(I):
    """On a rock in the middle of the rift: half a chapel. Whoever built it wanted to be seen from far off, and nobody ever came."""
    c = hexc("#5d5862"); W = 3.3; gable = lambda x: 4.15+3.0*(1-abs(x)/W); gone = lambda x: gable(x)-(1.5 if x > 1.9 else .9 if x > 1.0 else .25)
    for k, (w, d, h) in enumerate(((7.9, 2.3, .26), (6.6, 1.7, .24))): [block(I, (x, -.35+.10*k, .20*k-.06), (w/5*1.02, d, h+.06), shade(OLD, R.uniform(.84, 1.02)), chops=3, chop=.10, line=.018) for x in [(-2+i)*w/5 for i in range(5)]]
    # behind the front: dark, and something red in it. The back wall first, then what is left of the sides
    n = 14; P = [(-2.9, .5, .3), (2.9, .5, .3), (2.9, .5, 3.9), (1.2, .5, 5.2), (0, .5, 6.3), (-2.9, .5, 4.0)]; I.mesh(P, [list(range(6))], hexc("#12090e"), hull=0)
    q = [(math.sin(a)*.84, .40, 3.95+math.cos(a)*.84) for a in [k*math.tau/16 for k in range(16)]]; I.mesh(q, [list(range(16))[::-1]], hexc("#ff3b46"), hull=0, mat="glow"); I.mesh([(math.sin(a)*.42, .39, 3.95+math.cos(a)*.42) for a in [k*math.tau/12 for k in range(12)]], [list(range(12))[::-1]], hexc("#ffb08a"), hull=0, mat="glow")
    I.mesh([(-.62, .39, .42), (.62, .39, .42), (.44, .39, 1.0), (.16, .39, 1.5), (-.10, .39, 1.25), (-.40, .39, 1.0)], [list(range(6))], hexc("#7a1626"), hull=0, mat="glow")
    masonry(I, -W, W, .36, 7.2, 0, .74, lambda x, z: abs(x) < W and z < gone(x) and not arch_in(x, z-.36, .92, 2.55) and math.hypot(x, z-3.95) > 1.16, c=c)
    tube(I, [(math.cos(a)*1.02, -.40, 3.95+math.sin(a)*1.02) for a in [k*math.tau/18 for k in range(18)]], [.13]*18, shade(ST, 1.15), 6, .034, closed=True)
    for k in range(8): a = k*math.tau/8+.2; e = 1.0 if k not in (2, 5) else .55; tube(I, [(0+math.cos(a)*.22, -.30, 3.95+math.sin(a)*.22), (math.cos(a)*e, -.34, 3.95+math.sin(a)*e)], [.055, .060], OLD, 5, .024)
    tube(I, [(math.cos(a)*.22, -.32, 3.95+math.sin(a)*.22) for a in [k*math.tau/10 for k in range(10)]], [.06]*10, OLD, 5, .022, closed=True)
    Q = [(-1.05, .30), (-1.05, 1.52), (-.80, 2.25), (-.42, 2.78), (0, 3.02), (.42, 2.78), (.80, 2.25), (1.05, 1.52), (1.05, .30)]; tube(I, [(x, -.40, z) for x, z in Q], [.13]*9, shade(ST, 1.12), 6, .034)          # the doorway
    # a door that hangs by one hinge
    for k in range(3): block(I, (.66+.20*k, -.62-.10*k, .42+.05*k), (.21, .10, 1.62-.12*k), WOOD, yaw=-.5, side=.10, chops=2, chop=.08, line=.014, hull=.026)
    # what holds it up on both sides, and the thorns of stone on top
    for x, h in ((-3.55, 4.9), (3.55, 3.5)):
        block(I, (x, -.10, -.05), (1.02, 1.30, .55), OLD, chops=3, chop=.10); [block(I, (x+R.uniform(-.03, .03), -.05, .46+.72*j), (.86-.05*j, 1.06-.07*j, .75), shade(c, R.uniform(.84, 1.08)), chops=3, chop=.12, tilt=.02, line=.018) for j in range(int((h-.5)/.72))]
        if x < 0: V = [(x+s*.36, -.05+t*.40, h) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]+[(x, -.05, h+1.7)]; solid(I, V, [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]], c, .040, .020); block(I, (x, -.05, h-.10), (.98, 1.06, .16), shade(ST, 1.1), chops=3, chop=.1)
    bar(I, (-.10, 0, 6.65), (-.16, 0, 8.05), .20, .18, OLD, .9); bar(I, (-.14, 0, 7.55), (-.66, 0, 7.62), .19, .17, OLD, 1.15); bar(I, (-.14, 0, 7.55), (.36, 0, 7.46), .19, .17, OLD, 1.15)
    rag(I, (-2.5, -.50, 3.4), (-1.5, -.50, 3.5), 6, 1.5); rag(I, (1.6, -.50, 3.1), (2.5, -.50, 3.0), 5, 1.1)
    # and what has come down lies about
    for x, y, s in ((4.6, -.5, .62), (4.9, .3, .5), (2.7, -1.5, .40), (-4.5, -.4, .5), (5.3, -.9, .34), (3.6, -1.3, .30)): block(I, (x, y, -.05), (s, s*.8, s*.66), shade(c, R.uniform(.8, 1.05)), yaw=R.uniform(0, 3), chops=4, chop=.3, tilt=.12, foot=.2)
def m_gate(I):
    """The back door of Hell. Nobody has opened it for nine hundred years, and the red comes through the cracks."""
    c = hexc("#4b4149")
    for e in (-1, 1): block(I, (e*1.42, 0, -.05), (.92, .96, .46), OLD, chops=3, chop=.12); [block(I, (e*(1.40+.02*j), 0, .38+.70*j), (.74-.03*j, .80, .73), shade(c, R.uniform(.88, 1.10)), side=-e*.02, chops=3, chop=.14, tilt=.03, line=.020) for j in range(4)]
    for k in range(5): x = -1.24+.62*k; block(I, (x, 0, 3.10+.24*(1-abs(k-2)/2)), (.68, .84, .56), shade(c, R.uniform(.95, 1.15)), side=-.10*(k-2), chops=3, chop=.16, tilt=.03, line=.020)
    I.mesh([(-1.08, .14, .02), (1.08, .14, .02), (1.08, .14, 3.2), (-1.08, .14, 3.2)], [[0, 1, 2, 3]], hexc("#ff4a2a"), hull=0, mat="glow")
    for e in (-1, 1):
        for k in range(3): block(I, (e*(.20+.345*k), .0, .06+R.uniform(0, .05)), (.300, .15, 3.02-R.uniform(0, .12)), hexc("#3a2826"), side=R.uniform(-.008, .008), chops=2, chop=.06, tilt=.01, line=.016, hull=.026)
        for z in (.62, 1.62, 2.52): block(I, (e*.55, -.10, z), (1.02, .06, .15), hexc("#2c2a30"), chops=2, chop=.1, tilt=.01, line=.014, hull=.022); [I.stroke([(e*(.22+.33*k), -.15, z+.10), (e*(.22+.33*k), -.15, z+.05)], .045, 0, 0, color=hexc("#8a868c")) for k in range(3)]
        tube(I, [(e*.17+math.cos(a)*.13, -.18, 1.38+math.sin(a)*.13) for a in [k*math.tau/10 for k in range(10)]], [.030]*10, hexc("#7a6a58"), 5, .018, closed=True)
    skull(I, (0, -.42, 3.36), .92, 0.0, 2, .1)
    # a board on a nail, for what has to be said
    for x in (-.46, .46): I.stroke([(x*.3, -.20, 2.62), (x, -.22, 2.28)], .020, .003, .05, color=hexc("#8d8478"))
    block(I, (0, -.24, 1.66), (1.50, .08, .74), hexc("#6a4c38"), side=.05, chops=2, chop=.08, tilt=.01, line=.016, hull=.028)
def m_urn(I): urn(I, -.02)
def m_highurn(I): plinth(I, .78, .74, 1.02, OLD, 1, False); urn(I, 1.0, .92)
def m_rubble(I): stones(I, 6, .55, .16, .42)
def m_rubbleb(I): stones(I, 4, .40, .26, .58, OLD)
def m_chain(I):
    for x in (-1.15, 1.15): block(I, (x, 0, -.05), (.26, .26, 1.12), DK, side=.05*x, chops=3, chop=.14, taper=.03, top=.5)
    a, b, n = np.array([-1.06, -.10, .90]), np.array([1.06, -.10, .92]), 13
    for k in range(n): u = (k+.5)/n; p = a*(1-u)+b*u-np.array([0, 0, .52*4*u*(1-u)]); t = norm(b-a-np.array([0, 0, .52*4*(1-2*u)*1.0])); g = norm(np.cross(t, (0, 1, 0))); s = g if k % 2 else np.array([0, 1.0, 0]); tube(I, [p+t*c*.11+s*e*.050 for c, e in ((-1, -.6), (0, -1), (1, -.6), (1, .6), (0, 1), (-1, .6))], [.020]*6, hexc("#33303a"), 4, .014, closed=True)
def wall_(I, n, hs):
    for k in range(n):
        x = (k-(n-1)/2)*.52
        for j in range(hs[k]): block(I, (x+R.uniform(-.03, .03)+(.13 if j % 2 else -.05), R.uniform(-.03, .03), -.05+j*.33), (.53, .46, .37), shade(ST, R.uniform(.84, 1.08)), yaw=R.uniform(-.06, .06), side=R.uniform(-.03, .03), chops=3, chop=.16, tilt=.04, line=.018, hull=.034, foot=.3 if j == 0 else 0)
def m_wall(I): wall_(I, 5, (2, 3, 3, 2, 2))
def m_wallb(I): wall_(I, 4, (2, 2, 1, 2))
def m_fence(I):
    for k in range(6): x = -.95+.38*k; s = R.uniform(-.10, .10); h = R.uniform(1.0, 1.35); tube(I, [(x, 0, -.05), (x+s*.6, 0, h*.6), (x+s*1.2, 0, h)], [.030, .028, .026], hexc("#2b2830"), 5, .016); tube(I, [(x+s*1.2, 0, h-.02), (x+s*1.25, 0, h+.07), (x+s*1.35, 0, h+.24)], [.03, .062, .004], hexc("#3a3640"), 4, .014, flat=True)
    for z in (.30, .88): tube(I, [(-1.05, -.03, z), (0, -.03, z+.03), (1.02, -.03, z-.02)], [.024]*3, hexc("#2b2830"), 4, .014)
def m_thorn(I):
    for k in range(4): branch(I, (R.uniform(-.2, .2), R.uniform(-.1, .1), 0), (R.uniform(-1, 1), R.uniform(-.4, .2), 1), .9, .045, 1)
def m_tree(I):
    c = hexc("#2c2228"); P = [np.array(p, float) for p in ((0, 0, -.1), (.10, 0, .9), (-.08, .05, 1.8), (.16, .05, 2.6), (.05, 0, 3.4))]; tube(I, curve(P, 3), [.24-.013*k for k in range(13)], c, 7, .030)
    for z, x, d in ((1.6, -.06, (-1, -.2, .55)), (2.3, .10, (1, 0, .6)), (2.9, .12, (-.8, .1, .7)), (3.3, .06, (.5, -.1, 1)), (3.4, .05, (-.3, 0, 1))): branch(I, (x, 0, z), d, 1.35, .085, 2, c, .2)
def m_tuft(I): tuft(I, 15, .52, hexc("#54232b"))
def m_tuftb(I): tuft(I, 13, .66, hexc("#3b2430"))
def m_skulls(I):
    for x, y, s, a in ((0, 0, .34, .3), (.36, -.10, .30, -.5), (-.34, .08, .32, 1.0)): skull(I, (x, y, .02), s, a, 0, .1)
def m_trunk(I):
    """What the leaves over a hiding place hang on: short, thick, and bent under them."""
    c = hexc("#33262a"); P = [np.array(p, float) for p in ((0, 0, -.1), (.22, 0, .8), (-.10, .05, 1.7), (.26, .05, 2.5), (.10, 0, 3.2))]; tube(I, curve(P, 3), [.46-.021*k for k in range(13)], c, 8, .034)
    for a in range(5): q = a*1.257+.4; tube(I, curve([np.array(p, float) for p in ((0, 0, .45), (math.cos(q)*.42, math.sin(q)*.36, .16), (math.cos(q)*.95, math.sin(q)*.8, -.08))], 3), [.20-.022*k for k in range(7)], c, 6, .026)
    for z, x, d in ((1.5, 0, (-1, -.2, .62)), (2.1, .08, (1, -.2, .66)), (2.7, .24, (-.9, .1, .8)), (3.0, .16, (1, .1, .9))): branch(I, (x, 0, z), d, 1.75, .15, 2, c, .2)
def dead_hand(I, s, tw, curl, c=hexc("#b4b7a2")):
    """Somebody down there is still trying. Thin, grey, with nails nobody has cut."""
    q = lambda p: np.array([(p[0]*math.cos(tw)-p[1]*math.sin(tw))*s, (p[0]*math.sin(tw)+p[1]*math.cos(tw))*s, p[2]*s]); tube(I, [q(p) for p in ((0, 0, -.6), (.03, 0, -.1), (-.02, 0, .34), (0, 0, .50))], [.105*s, .10*s, .066*s, .075*s], c, 7, .026); tube(I, [q(p) for p in ((0, 0, .48), (0, -.01, .60), (0, -.02, .72))], [.080*s, .135*s, .115*s], c, 8, .026)
    for k in range(4): x = -.105+.07*k; a = (-.5, -.16, .16, .5)[k]; L = (.26, .33, .31, .25)[k]; P = [(x, -.02, .69), (x+a*L*.5, -.03-curl*.2, .69+L*.62), (x+a*L*.72, -.05-curl*.75, .69+L*(1.12-.45*curl)), (x+a*L*.80, -.06-curl*1.15, .69+L*(1.45-1.1*curl))]; tube(I, [q(p) for p in P], [.040*s, .036*s, .028*s, .005*s], c, 5, .018); I.stroke([q((x+a*L*.34, -.075-curl*.2, .69+L*.60)), q((x+a*L*.64, -.075-curl*.2, .69+L*.62))], .018, .006, .2)
    P = [(.09, -.02, .55), (.24, -.05, .66), (.30, -.10-curl*.3, .80), (.29, -.13-curl*.5, .90)]; tube(I, [q(p) for p in P], [.046*s, .040*s, .028*s, .005*s], c, 5, .018); [I.stroke([q((-.05+.05*k, -.09, .06+.1*k)), q((-.03+.045*k, -.09, .30+.05*k))], .014, .004, .4) for k in range(3)]
def m_handa(I): dead_hand(I, 1.0, .3, .10)
def m_handb(I): dead_hand(I, .94, -.5, .42)
names = [n[2:] for n in list(globals()) if n.startswith("m_")]; only = [a for a in sys.argv[1:] if not a.startswith("-")]; total = 0; sizes = {}
for i, n in enumerate(names):
    if only and n not in only: continue
    R.seed(100+i); I = Stone(200+i); globals()["m_"+n](I); finish(I, n); q = np.array(I.V); sizes[n] = [round(float(v), 2) for v in (*np.abs(q[:, :2]).max(0), q[:, 2].max())]; t = sum(len(f)-2 for f in I.F); total += t; print("%s %d" % (n, t), end="  ")
inkkit.export(os.path.join(HERE, "../../assets/models/stones.glb")); import json; json.dump(sizes, open(os.path.join(HERE, "stones.json"), "w")) if not only else None          # half width, half depth, height: build_yard.py asks
print("\nOK stones", len(names), "tris", total)
