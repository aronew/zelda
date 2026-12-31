"""Stone, bone and iron with the light painted on, for places that are lit by fire alone. Where the flames stand is known when the place is built, so their light goes into the colours, corner by corner; shaders/rock.gdshader only lays the hand of the brush over it, and the smoke.
Everything is given in Blender axes: x right, y away from the camera, z up."""
import math, random
import numpy as np, bmesh
from mathutils.bvhtree import BVHTree
import inkkit
from inkkit import Ink, INK, Vector, Matrix, hexc, shade, bpy
inkkit.MATS += [m for m in ("rock", "paved") if m not in inkkit.MATS]
R = random.Random(9); VIEW = np.array([0, .79, -.61]); SUN = np.array([-.50, -.44, .75]); SUN = SUN/np.linalg.norm(SUN)
flames = []                                     # x, y, z, size
shore = [lambda x, y: np.full(np.shape(x), 99.0)]          # how far it is to the lava from here
cool = [lambda x, y: np.zeros(np.shape(x))]                # 1: up there, where the light is blue
sm = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x, float)-a)/(b-a), 0, 1))
norm = lambda v: np.asarray(v, float)/max(1e-9, np.linalg.norm(v))
BONE, HORN, STONE, IRON = hexc("#5f5047"), hexc("#362b26"), hexc("#4a413e"), hexc("#3d3532")
GLOW, BELOW, COOLER = [np.array([1.30, .60, .24])], [np.array([1.05, .40, .16])], [np.array([.84, 1.0, 1.24])]          # what colour the flames throw, what comes up from below, and what the light is where it is cold
FIRE, HOT, EMBER = hexc("#ff8a34"), hexc("#ffc563"), hexc("#d8481c")

def lit(P, N, c, under=1.0):
    """The colour c at these points: a little light from the upper left, the flames that stand near, and what the lava throws up from below."""
    P, N = np.atleast_2d(np.asarray(P, float)), np.atleast_2d(np.asarray(N, float)); c = np.broadcast_to(np.asarray(c, float), P.shape); s = N@SUN; a = .46+.34*sm(.02, .30, s)+.30*sm(.50, .74, s)-.12*sm(.0, -.6, s)
    w = np.zeros(len(P))
    for x, y, z, size in flames:
        d = np.array([x, y, z+.35*size])-P; l = np.linalg.norm(d, axis=1)+1e-6; near = l < 7*size
        if near.any(): w += near*size*(1.10*np.exp(-(l/(1.5*size))**2)+.34*np.exp(-(l/(3.4*size))**2))*np.clip(.30+.80*np.einsum("ij,ij->i", N, d)/l, 0, 1.1)
    k = np.exp(-shore[0](P[:, 0], P[:, 1])/1.3)*under; b = np.clip(.42-.72*N[:, 2], 0, 1)*k*np.exp(-np.clip(P[:, 2], 0, None)/1.5); f = cool[0](P[:, 0], P[:, 1])[:, None]
    a = a[:, None]*(1-f*.10); return np.clip(c*a*((1-f)*np.array([1.02, .98, .95])+f*COOLER[0])+(c*.75+.10)*(w[:, None]*GLOW[0]+b[:, None]*(1-f)*BELOW[0]), 0, 1)

class Stone(Ink):
    def lay(self, V, F, C, mat="rock", smooth=False):
        """A surface with its own colour in every corner: C holds an array for each face, or one colour for each point."""
        b = len(self.V); per = not isinstance(C, list); C = np.asarray(C, float) if per else C
        self.V += [tuple(map(float, v)) for v in V]; self.UV += [(0, 0)]*len(V); self.UV2 += [(0, 0)]*len(V)
        for i, f in enumerate(F): self.F.append([b+int(k) for k in f]); self.C.append(C[list(f)] if per else np.asarray(C[i], float)); self.S.append(smooth); self.M.append(inkkit.MATS.index(mat))
    def shell(self, V, F, h, N=None):
        """The black line round the outside."""
        V = np.asarray(V, float)
        if N is None: N = corner_normals(V, F)
        J = np.array([self.r.uniform(.75, 1.35) for _ in V])[:, None]; H = V+N*h*J; b = len(self.V); self.V += [tuple(map(float, v)) for v in H]; self.UV += [(0, 0)]*len(V); self.UV2 += [(0, 0)]*len(V)
        for f in F:
            if face_normal(V, f)@VIEW > -.5: self.F.append([b+int(k) for k in reversed(f)]); self.C.append(INK); self.S.append(False); self.M.append(inkkit.MATS.index("hull"))
    def build(self, name, parent=None, loc=(0, 0, 0)):
        me = bpy.data.meshes.new(name); me.from_pydata(self.V, [], self.F)
        for m in inkkit.MATS: me.materials.append(bpy.data.materials[m])
        me.polygons.foreach_set("material_index", self.M); me.polygons.foreach_set("use_smooth", self.S); lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv)
        for nm, src in (("UVMap", self.UV), ("UV2", self.UV2)): l = me.uv_layers.new(name=nm); l.data.foreach_set("uv", np.array(src, 'f')[lv].ravel())
        col = np.concatenate([c if isinstance(c, np.ndarray) and c.ndim == 2 else np.tile(np.asarray(c, float), (len(f), 1)) for c, f in zip(self.C, self.F)]); ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER'); ca.data.foreach_set("color", np.c_[col, np.ones(len(col))].astype('f').ravel()); me.color_attributes.active_color = ca
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.parent = parent; o.location = loc; return o
def face_normal(V, f):
    n = np.zeros(3); q = [V[k] for k in f]
    for i in range(len(q)): n += np.cross(q[i], q[(i+1) % len(q)])
    return norm(n)
def corner_normals(V, F):
    N = np.zeros((len(V), 3))
    for f in F:
        n = face_normal(V, f)
        for k in f: N[k] += n
    l = np.linalg.norm(N, axis=1); N[l < 1e-6] = (0, 0, 1); return N/np.maximum(l, 1e-6)[:, None]

def solid(I, V, F, c, hull=.036, line=.016, edge=.32, vary=.07, glint=.5, under=1.0, foot=.0):
    """A body with flat faces: light on every corner, ink along its edges, and here and there a chipped edge that catches the light."""
    V = np.asarray(V, float); N = [face_normal(V, f) for f in F]; cs = c if isinstance(c, list) else [c]*len(F); C = []; lo = V[:, 2].min()
    for f, n, k in zip(F, N, cs):
        P = V[list(f)]; q = lit(P, np.tile(n, (len(f), 1)), np.asarray(k)*(1+R.uniform(-vary, vary)), under)
        if foot: q = q*(1-foot*np.exp(-(P[:, 2]-lo)/.30))[:, None]
        C.append(q)
    I.lay(V, F, C)
    if hull: I.shell(V, F, hull)
    if not line: return
    E = {}
    for i, f in enumerate(F):
        for a, b in zip(f, list(f[1:])+[f[0]]): E.setdefault((min(a, b), max(a, b)), []).append(i)
    for (a, b), fs in E.items():
        if len(fs) < 2 or all(N[i]@VIEW > .15 for i in fs) or N[fs[0]]@N[fs[1]] > math.cos(edge): continue
        p, q = V[a], V[b]; l = np.linalg.norm(q-p)
        if l < .06: continue
        I.stroke([p, q], line*R.uniform(.65, 1.2), min(.008, l*.02), .18, gap=.05 if R.random() < .5 else 0)
        i = max(fs, key=lambda i: N[i]@SUN)
        if glint and l > .22 and N[i]@SUN > .25 and N[i]@VIEW < -.1 and R.random() < glint:                # just inside the edge, on the face that has the light
            m = V[list(F[i])].mean(0); s = (m-(p+q)/2); d = (q-p)/l; s = norm(s-d*(s@d)); u, v = sorted((R.uniform(.05, .45), R.uniform(.55, .95))); g = lambda t: p+(q-p)*t+s*line*1.5+N[i]*.004; k = lit([g(.5)], [N[i]], cs[i] if isinstance(c, list) else c)[0]
            I.stroke([g(u), g((u+v)/2), g(v)], line*.70, .006, .4, gap=.10, color=tuple(np.clip(k*1.42+.015, 0, 1)))
def hewn(size, seed, chops=4, chop=.25, taper=.0, tilt=.05, top=None, bottom=False):
    """A block with corners knocked off: a box cut by planes. top: how steep the cuts are that give it a point."""
    r = random.Random(seed); sx, sy, sz = [s/2 for s in size]; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts: v.co = Vector((v.co.x*size[0]*1.6, v.co.y*size[1]*1.6, v.co.z*size[2]*1.6))
    planes = []
    for ax, h in ((0, sx), (1, sy), (2, sz)):
        for s in (-1, 1):
            n = Vector((0, 0, 0)); n[ax] = s
            if not (ax == 2 and s < 0):
                for k in range(3):
                    if k != ax: n[k] += r.uniform(-tilt, tilt)
                if ax < 2: n.z += taper
            p = Vector((0, 0, 0)); p[ax] = s*h; planes.append((p, n.normalized()))
    if top:
        for _ in range(3): a = r.uniform(0, math.tau); n = Vector((math.cos(a)*top*r.uniform(.6, 1.3), math.sin(a)*top*r.uniform(.6, 1.3), 1)).normalized(); planes.append((Vector((r.uniform(-.25, .25)*sx, r.uniform(-.25, .25)*sy, sz*r.uniform(.72, .98))), n))
    for _ in range(chops):
        n = Vector((r.choice((-1, 1))*r.uniform(.5, 1)/size[0], r.choice((-1, 1))*r.uniform(.5, 1)/size[1], r.uniform(-.1, 1)/size[2]))
        if r.random() < .3: n[r.randrange(2)] = 0
        n.normalize(); reach = abs(n.x)*sx+abs(n.y)*sy+abs(n.z)*sz; planes.append((n*reach*(1-r.uniform(.4, 1)*chop), n))
    for p, n in planes:
        g = bm.verts[:]+bm.edges[:]+bm.faces[:]; res = bmesh.ops.bisect_plane(bm, geom=g, plane_co=p, plane_no=n, clear_outer=True, dist=1e-5); e = [x for x in res["geom_cut"] if isinstance(x, bmesh.types.BMEdge)]
        if e: bmesh.ops.contextual_create(bm, geom=e)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.012); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.verts.index_update(); V = np.array([v.co[:] for v in bm.verts]); V[:, 2] += sz; F = [[v.index for v in f.verts] for f in bm.faces if bottom or f.normal.z > -.9]; bm.free(); return V, F
def place(V, at, yaw=0.0, back=0.0, side=0.0, s=1.0):
    """Turn it, lean it back so that the camera sees its face, and set it down."""
    M = np.array((Matrix.Rotation(yaw, 3, 'Z') @ Matrix.Rotation(-back, 3, 'X') @ Matrix.Rotation(side, 3, 'Y'))); return np.asarray(V)@M.T*s+np.asarray(at, float)
def tube(I, P, rad, c, n=8, hull=.032, flat=False, cap=True, dark=None, closed=False, up=(0, 0, 1)):
    """A round thing along a line. The light runs softly over it; flat: with edges instead."""
    P = np.asarray(P, float); m = len(P); rad = np.asarray([r if isinstance(r, tuple) else (r, r) for r in rad], float); T = np.array([norm((P[(i+1) % m] if closed or i < m-1 else P[i])-(P[i-1] if closed or i else P[i])) for i in range(m)]); V, N = [], []
    s = None
    for i in range(m):
        ref = np.cross(T[i], up) if s is None else s-T[i]*(s@T[i]); s = norm(ref) if np.linalg.norm(ref) > 1e-4 else norm(np.cross(T[i], (1, .1, .2))); u = np.cross(s, T[i])
        for k in range(n): a = math.tau*(k+.5)/n; d = s*math.cos(a)*rad[i][0]+u*math.sin(a)*rad[i][1]; V.append(P[i]+d); N.append(norm(s*math.cos(a)/max(rad[i][0], 1e-3)+u*math.sin(a)/max(rad[i][1], 1e-3)))
    V, N = np.array(V), np.array(N); F = [[i*n+k, i*n+(k+1) % n, ((i+1) % m)*n+(k+1) % n, ((i+1) % m)*n+k] for i in range(m if closed else m-1) for k in range(n)]
    f = F[0]; g = face_normal(V, f)
    if g@N[f[0]] < 0: F = [q[::-1] for q in F]
    if cap and not closed: F += [[k for k in range(n)], [(m-1)*n+k for k in range(n)]]; F[-2] = F[-2] if face_normal(V, F[-2])@T[0] < 0 else F[-2][::-1]; F[-1] = F[-1] if face_normal(V, F[-1])@T[-1] > 0 else F[-1][::-1]
    c = np.asarray(c, float); cc = np.repeat(c if c.ndim == 2 else np.tile(c, (m, 1)), n, axis=0)
    if flat: C = [lit(V[q], np.tile(face_normal(V, q), (len(q), 1)), cc[q]) for q in F]; I.lay(V, F, C)
    else: I.lay(V, F, lit(V, N, cc), smooth=True)
    if hull: I.shell(V, F, hull, N)
    return V.reshape(m, n, 3)
def curve(P, k=6):
    """A soft line through a few points."""
    P = [np.asarray(p, float) for p in P]; out = []
    for i in range(len(P)-1):
        a, b, c, d = P[max(i-1, 0)], P[i], P[i+1], P[min(i+2, len(P)-1)]
        for j in range(k): t = j/k; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(out+[P[-1]])
def ringed(I, P, r, c, n=9, rings=9, hull=.034, tip=None):
    """A horn: dark at the root, the rings it grew in, a dull point."""
    Q = curve(P, 5); m = len(Q); u = np.arange(m)/(m-1); rr = r*(1-u**1.5)+.014; tip = np.asarray(tip if tip is not None else shade(c, 1.7)); C = np.asarray(c)*(1-sm(.55, 1, u))[:, None]+tip*sm(.55, 1, u)[:, None]; tube(I, Q, list(rr), C, n, hull)
    for k in range(1, rings+1):
        v = (k/(rings+1))**.92*.90*(m-1); i = min(m-2, int(v)); f = v-i; p = Q[i]*(1-f)+Q[i+1]*f; w = rr[i]*(1-f)+rr[i+1]*f; t = norm(Q[i+1]-Q[i]); g = -VIEW-t*(-VIEW@t); g = norm(g); s = np.cross(t, g)
        I.stroke([p+t*w*.22*(1-abs(a)/1.5)+(s*math.sin(a)+g*math.cos(a))*w*1.03 for a in (-1.45, -1.0, -.5, 0, .5, 1.0, 1.45)], .020*min(1.5, max(.8, r*5)), .003, .25)
def thorn(I, a, b, r, bend=(0, 0, 0), c=IRON, hull=.028, sides=4):
    """Bent, pointed, with one light side and one dark."""
    a, b = np.asarray(a, float), np.asarray(b, float); Q = [a, a*.62+b*.38+np.asarray(bend, float), a*.25+b*.75+np.asarray(bend, float)*.85, b]; tube(I, Q, [r, r*.80, r*.42, .012], c, sides, hull, flat=True)
    g = norm(np.cross(b-a, VIEW)); I.stroke([np.asarray(p)-VIEW*w*.9 for p, w in zip(Q, (r, r*.80, r*.42, .01))], .018, .004, .3)
def lathe(I, at, prof, c, n=14, hull=.034, squash=1.0):
    """Turned on a wheel: (radius, height) from the foot up."""
    at = np.asarray(at, float); m = len(prof); A = [math.tau*(k+.5)/n for k in range(n)]; V = np.array([at+(math.cos(a)*r, math.sin(a)*r*squash, z) for r, z in prof for a in A]); F = [[i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k] for i in range(m-1) for k in range(n)]; N = corner_normals(V, F); I.lay(V, F, lit(V, N, c), smooth=True)
    if hull: I.shell(V, F, hull, N)

# ---------------------------------------------------------------- the skull: modelled once, set down everywhere
def ell(p, c, r, turn=0.0):
    q = p-np.array(c)
    if turn: cs, sn = math.cos(turn), math.sin(turn); q = np.stack([q[..., 0]*cs+q[..., 2]*sn, q[..., 1], q[..., 2]*cs-q[..., 0]*sn], -1)
    r = np.array(r); a = np.linalg.norm(q/r, axis=-1); b = np.linalg.norm(q/(r*r), axis=-1); return a*(a-1)/np.maximum(b, 1e-6)
def rod(p, a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float); rb = ra if rb is None else rb; t = np.clip(((p-a)@(b-a))/((b-a)@(b-a)), 0, 1); return np.linalg.norm(p-a-t[..., None]*(b-a), axis=-1)-(ra+(rb-ra)*t)
def join(a, b, k): h = np.clip(.5+.5*(b-a)/k, 0, 1); return b+(a-b)*h-k*h*(1-h)
def carve(a, b, k): h = np.clip(.5-.5*(a+b)/k, 0, 1); return a+(-b-a)*h+k*h*(1-h)
def skull_shape(p):
    p = p.copy(); p[..., 0] = np.abs(p[..., 0]); d = ell(p, (0, .16, .80), (.460, .56, .43)); d = join(d, ell(p, (0, .40, .62), (.36, .34, .32)), .12)          # the dome
    d = join(d, ell(p, (0, -.18, .47), (.29, .30, .35)), .09); d = join(d, ell(p, (0, -.31, .225), (.250, .195, .15)), .07)                      # face and upper jaw
    d = join(d, rod(p, (.02, -.375, .715), (.37, -.225, .845), .085, .075), .07); d = join(d, ell(p, (.325, -.225, .455), (.125, .155, .085)), .05); d = join(d, rod(p, (.37, -.17, .47), (.455, .20, .55), .042, .050), .05)          # brow, cheek, and the arch behind it
    d = carve(d, ell(p, (.205, -.50, .605), (.145, .27, .122), .34), .035); d = carve(d, ell(p, (.052, -.53, .375), (.050, .17, .088), -.26), .022); d = carve(d, ell(p, (.565, .10, .66), (.165, .27, .21)), .07); return carve(d, ell(p, (.30, -.37, .285), (.085, .12, .085)), .05)
_model = {}
def skull_model():
    if _model: return _model
    from skimage import measure
    n = 60; lo, hi = np.array([-.62, -.68, .04]), np.array([.62, .82, 1.30]); ax = [np.linspace(lo[i], hi[i], n) for i in range(3)]; G = np.stack(np.meshgrid(*ax, indexing="ij"), -1); f = skull_shape(G); V, F, _, _ = measure.marching_cubes(f, 0, spacing=tuple((hi-lo)/(n-1))); V = V+lo
    me = bpy.data.meshes.new("s"); me.from_pydata(V.tolist(), [], F.tolist()); o = bpy.data.objects.new("s", me); bpy.context.collection.objects.link(o); m = o.modifiers.new("d", 'DECIMATE'); m.ratio = .16; ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V = np.array([v.co[:] for v in ev.vertices]); F = [list(p.vertices) for p in ev.polygons]; bpy.data.objects.remove(o)
    e = 1e-3; gr = np.stack([(skull_shape(V+d)-skull_shape(V-d)) for d in np.eye(3)*e], -1); N = gr/np.linalg.norm(gr, axis=1)[:, None]
    if face_normal(V, F[0])@N[F[0][0]] < 0: F = [q[::-1] for q in F]
    ao = np.ones(len(V))
    for h in (.04, .09, .17, .28): ao -= .62*np.clip(h-skull_shape(V+N*h), 0, None)/h*.42
    q = V.copy(); q[:, 0] = np.abs(q[:, 0]); eye = sm(.050, .012, ell(q, (.205, -.50, .605), (.145, .27, .122), .34))*sm(-.46, -.36, V[:, 1]); nose = sm(.030, .006, ell(q, (.052, -.53, .375), (.050, .17, .088), -.26))*sm(-.50, -.44, V[:, 1]); _model.update(V=V, F=F, N=N, ao=np.clip(ao, .16, 1), deep=np.maximum(eye, nose), tree=BVHTree.FromPolygons(V.tolist(), F)); L = []
    def on(x, z, off=.006): h = _model["tree"].ray_cast(Vector((x, -2, z)), Vector((0, 1, 0))); return None if h[0] is None else np.array(h[0])+np.array(h[1])*off*(1 if h[1].y < 0 else -1)
    def rim(cx, cz, rx, rz, turn, a0=0, a1=math.tau, k=22):
        P = []
        for j in range(k+1): a = a0+(a1-a0)*j/k; u, v = math.cos(a)*rx, math.sin(a)*rz; P.append(on(cx+u*math.cos(turn)-v*math.sin(turn), cz+u*math.sin(turn)+v*math.cos(turn)))
        return [p for p in P if p is not None]
    for s in (-1, 1): L += [(rim(s*.205, .605, .148, .126, s*.34), .020), (rim(s*.205, .605, .175, .150, s*.34, .5 if s > 0 else 1.0, 2.1 if s > 0 else 2.6, 10), .012), (rim(s*.052, .375, .052, .092, -s*.26), .014)]
    for l, w in (((( .02, 1.16), (.07, 1.05), (.01, .97), (.05, .88), (.02, .80)), .015), (((-.17, 1.13), (-.20, 1.04), (-.16, .99)), .010), (((.22, 1.08), (.25, 1.01), (.21, .95)), .010), (((-.30, .40), (-.24, .31), (-.23, .22)), .012), (((.30, .40), (.24, .31), (.23, .22)), .012), (((-.09, .74), (-.05, .69), (-.06, .64)), .012), (((.09, .74), (.05, .69), (.06, .64)), .012)): L.append(([p for p in (on(*q) for q in l) if p is not None], w))
    _model["lines"] = [(p, w) for p, w in L if len(p) > 1]; return _model
def skull(I, at, s, yaw, horns=2, back=.16, c=BONE, eyes=None, side=0.0, teeth=True, line=1.0):
    """horns: 0, 1 (the other one is broken off) or 2."""
    M = skull_model(); X = lambda p: place(p, at, yaw, back, side, s); V = X(M["V"]); N = place(M["N"], (0, 0, 0), yaw, back, side); F = M["F"]; C = lit(V, N, c)*(M["ao"]**1.15)[:, None]; k = M["deep"][:, None]; hole = np.array(hexc("#120d0b")) if eyes is None else np.asarray(eyes); C = C*(1-k)+hole*k; C *= (1-.38*np.exp(-(V[:, 2]-V[:, 2].min())/(.22*s)))[:, None]
    I.lay(V, F, C, smooth=True); I.shell(V, F, .034*line, N)
    for p, w in M["lines"]: I.stroke(X(np.array(p)), w*s**.6*line*.72, .003, .12 if len(p) > 12 else .4)
    for sx in (-1, 1):                                                   # the hollow of the temple, drawn with the pen
        for j in range(8):
            q = [M["tree"].ray_cast(Vector((sx*2, .02+.045*j+u*.10, .56+u*.20+.006*j)), Vector((-sx, 0, 0)))[0] for u in (-.5, 0, .5)]
            if all(x is not None for x in q): I.stroke(X(np.array([np.array(x)+(sx*.008, 0, 0) for x in q])), .006*s**.6*line, .002, .5)
    if teeth:
        for j in range(8):
            u = (j-3.5)/3.5; big = j in (1, 6); x = u*.218; y = -.488+.150*u*u; l = .225 if big else .135-.02*abs(u); r = .044 if big else .040; q = X([(x, y+.01, .135), (x*1.02, y-.012, .09), (x*1.0, y+.0, .115-l)]); tube(I, q, [r*s, r*s*.95, r*s*.25], shade(c, 1.12), 6, .014*line)
    for e in (-1, 1):
        if horns == 0: continue
        if horns == 1 and e == 1: tube(I, X([(e*.37, .10, .98), (e*.47, .10, 1.03), (e*.54, .10, 1.07)]), [.135*s, .125*s, .10*s], HORN, 8, .03, flat=True); continue
        ringed(I, X([(e*.34, .10, .96), (e*.62, .10, 1.07), (e*.83, .04, 1.32), (e*.82, -.06, 1.66), (e*.64, -.12, 1.92)]), .150*s, HORN, 9, 9, .032*line)
def foot_of(at, s, yaw, w=.56, d=.62): return [tuple(place([(a*w, b*d+.10, 0)], (at[0], at[1], 0), yaw, 0, 0, s)[0][:2]) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
def ribcage(I, at, s, yaw, c=BONE, n=9, gone=()):
    """What is left of something as long as a boat: the back bone with its fins, and ribs that go down to the ground."""
    X = lambda p: place(p, at, yaw, 0, 0, s); top = lambda u: np.array([.10*math.sin(u*3), -1.35+3.1*u, .98+.42*math.sin(math.pi*min(1, .22+u*.80))-.10*u]); r = random.Random(int(at[0]*7))
    for k in range(n):
        u = k/(n-1); a = top(u); w = .60+.34*math.sin(math.pi*(.20+.66*u)); t = .084+.022*math.sin(math.pi*u); fall = 1-.55*max(0, u-.55)
        for e in (-1, 1):
            P = [a+(e*.08, 0, -.03), a+(e*w*.55, -.05, .02), a+(e*w*.98, -.14, -.34*fall), a+(e*w*1.03, -.24, -.74*fall), (a[0]+e*w*.80, a[1]-.34, .02 if u < .75 else .30)]
            if (k, e) in gone: P = P[:3]
            Q = curve(X(P), 4); m = len(Q); tube(I, Q, [(t*s*(1.0-.50*(j/(m-1))**2)*(1.0+.25*math.exp(-j*.9)),)*2 for j in range(m)], c, 7, .030)
            if r.random() < .7: j = r.randrange(3, m-2); d = Q[j+1]-Q[j]; I.stroke([Q[j]-VIEW*t*s, Q[j]+d*.5-VIEW*t*s, Q[j]+d*1.1-VIEW*t*s*1.02], .012, .004, .5)
        V, F = hewn((.23, .25, .22), 40+k, 4, .28, tilt=.06, bottom=True); solid(I, X(V+a+(0, 0, -.15)), F, shade(c, 1.04), .026, .016); h = (.44+.12*math.sin(math.pi*u))*(1-.30*u)*r.uniform(.88, 1.12); q = a+(0, .03, .02); tube(I, X([q, q+(0, .05, h*.35), q+(0, .16, h*.80), q+(0, .22, h)]), [(.085*s, .070*s), (.050*s, .062*s), (.052*s, .070*s), (.072*s, .062*s)], c, 6, .026, flat=True); I.stroke(X([q+(0, -.09, .05), q+(0, -.03, h*.4), q+(0, .06, h*.85)]), .009, .004, .4)
        if k == 0: tube(I, X([a+(0, -.10, -.05), a+(0, -.19, -.05)]), [.125*s, .11*s], shade(c, 1.20), 9, .026)
