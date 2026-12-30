"""Ink kit: builds chunky, hand-inked meshes in Blender.

Every object carries up to four kinds of surface, told apart by material name:
  toon   - cel-shaded body, colour stored per face (sRGB values)
  hull   - inside-out shell that draws the black silhouette
  ink    - camera-facing brush strokes (width/tangent packed in the UVs)
  glow   - unlit emissive colour
Blender axes here: x right, y away from camera, z up.
"""
import math, random
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

MATS = ["toon", "hull", "ink", "glow"]
INK = (0.047, 0.040, 0.036)

def hexc(h):
    h = h.lstrip("#"); return tuple(int(h[i:i+2], 16)/255 for i in (0, 2, 4))

def shade(c, k):
    return tuple(min(1, max(0, v*k)) for v in c)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for m in MATS: bpy.data.materials.new(m)

def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None); bpy.context.collection.objects.link(o)
    o.parent = parent; o.location = loc; return o

CAM = None      # the way the camera looks, for things that never turn: lines and outlines it can never see are left out
STEP = [.16]    # how finely brush strokes are cut

class Ink:
    def __init__(self, seed=0):
        self.V, self.F, self.C, self.S, self.M = [], [], [], [], []
        self.UV, self.UV2 = [], []          # one entry per vertex
        self.r = random.Random(seed)

    def _add(self, V, F, cols, smooth, mat, uv=None, uv2=None):
        b = len(self.V); n = len(V)
        self.V += [tuple(v) for v in V]
        self.UV += uv or [(0, 0)]*n; self.UV2 += uv2 or [(0, 0)]*n
        for i, f in enumerate(F):
            self.F.append([b+k for k in f]); self.C.append(cols[i] if isinstance(cols, list) else cols)
            self.S.append(smooth); self.M.append(MATS.index(mat))

    def mesh(self, V, F, color, smooth=False, hull=0.03, mat="toon", xf=None):
        V = [Vector(v) for v in V]
        if xf is not None: V = [xf @ v for v in V]
        self._add(V, F, color, smooth, mat)
        if hull:
            N = [Vector() for _ in V]
            for f in F:
                a = Vector()
                for i in range(len(f)):
                    p, q = V[f[i]], V[f[(i+1) % len(f)]]
                    a += p.cross(q)
                if a.length > 1e-9:
                    a.normalize()
                    for k in f: N[k] += a
            if CAM is not None:          # an outline only shows round the back of what faces you
                def away(f):
                    a = Vector()
                    for i in range(len(f)): a += V[f[i]].cross(V[f[(i+1) % len(f)]])
                    return a.length < 1e-9 or a.normalized().dot(CAM) > -.5
                F = [f for f in F if away(f)]
            H = []
            for v, n in zip(V, N):
                n = n.normalized() if n.length > 1e-6 else Vector((0, 0, 1))
                H.append(v + n*hull*self.r.uniform(.75, 1.35))
            self._add(H, [list(reversed(f)) for f in F], INK, False, "hull")
        return V

    def stroke(self, pts, width=.022, wobble=.008, taper=.35, step=None, gap=0.0, color=INK):
        """Brush stroke through pts; tapered ends, uneven pressure, optional dry gaps."""
        P = [Vector(p) for p in pts]; out = []; step = step or STEP[0]
        for a, b in zip(P, P[1:]):
            n = max(1, int((b-a).length/step))
            out += [a.lerp(b, i/n) for i in range(n)]
        out.append(P[-1])
        if len(out) < 3: out = [P[0], P[0].lerp(P[-1], .5), P[-1]]
        r = self.r; n = len(out)
        out = [p+Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))*wobble*(0 < i < n-1) for i, p in enumerate(out)]
        V, F, uv, uv2 = [], [], [], []
        ph = r.uniform(0, 6)
        for i, p in enumerate(out):
            t = (out[min(i+1, n-1)]-out[max(i-1, 0)])
            t = t.normalized() if t.length > 1e-7 else Vector((1, 0, 0))
            u = i/(n-1); e = min(u, 1-u)/max(taper, .01)
            w = width*(.25+.75*min(1, e)**.6)*(1+.35*math.sin(ph+u*7)+r.uniform(-.2, .2))
            g = Vector((t.x, t.z, -t.y))            # to Godot axes
            th = math.atan2(g.z, g.x)/(2*math.pi)+.5; phi = (math.asin(max(-1, min(1, g.y)))/math.pi)+.5
            for s in (-1, 1):
                V.append(p+Vector((0, 0, s*1e-4))); uv.append((w*s+.5, 1-0.0)); uv2.append((th, 1-phi))
        for i in range(n-1):
            if gap and r.random() < gap: continue
            k = i*2; F.append([k, k+1, k+3, k+2])
        self._add(V, F, color, False, "ink", uv, uv2)

    def tube(self, pts, radii, color, n=8, hull=.025, smooth=True, xf=None, flat=1.0, cols=None, mat="toon"):
        """Lofted tube. radii: r or (rx, ry) per point; closes both ends."""
        P = [Vector(p) for p in pts]; V, F, C = [], [], []
        ref = Vector((0, 1, 0))
        t0 = (P[-1]-P[0]).normalized()
        if abs(t0.dot(ref)) > .9: ref = Vector((0, 0, 1))
        for i, p in enumerate(P):
            t = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized()
            s = t.cross(ref).normalized(); u = s.cross(t).normalized()
            rx, ry = radii[i] if isinstance(radii[i], tuple) else (radii[i], radii[i]*flat)
            for k in range(n):
                a = 2*math.pi*(k+.5)/n
                V.append(p+s*math.cos(a)*rx+u*math.sin(a)*ry)
        for i in range(len(P)-1):
            for k in range(n):
                a, b = i*n+k, i*n+(k+1) % n
                F.append([a, b, b+n, a+n]); C.append(cols[k % len(cols)] if cols else color)
        F.append(list(reversed(range(n)))); F.append([(len(P)-1)*n+k for k in range(n)]); C += [color, color]
        # orient outward
        c = sum(V[:n], Vector())/n; f = F[0]
        nn = (V[f[1]]-V[f[0]]).cross(V[f[2]]-V[f[0]])
        if nn.dot(V[f[0]]-c) < 0: F = [list(reversed(q)) for q in F]
        self.mesh(V, F, C, smooth, hull, mat, xf); return V

    def ball(self, c, r, color, n=10, m=7, hull=.025, xf=None, mat="toon"):
        rx, ry, rz = r if isinstance(r, tuple) else (r, r, r); c = Vector(c)
        V = [c+Vector((0, 0, -rz))]; F = []
        for i in range(1, m):
            a = -math.pi/2+math.pi*i/m
            for k in range(n):
                b = 2*math.pi*k/n
                V.append(c+Vector((rx*math.cos(a)*math.cos(b), ry*math.cos(a)*math.sin(b), rz*math.sin(a))))
        V.append(c+Vector((0, 0, rz))); top = len(V)-1
        for k in range(n):
            q = (k+1) % n
            F.append([0, 1+q, 1+k])
            for i in range(m-2):
                a = 1+i*n; F.append([a+k, a+q, a+n+q, a+n+k])
            a = 1+(m-2)*n; F.append([a+k, a+q, top])
        self.mesh(V, F, color, True, hull, mat, xf)

    def spike(self, base, tip, r, color, bend=(0, 0, 0), n=5, hull=.02, flat=.6, smooth=False, cols=None):
        b, t = Vector(base), Vector(tip); m = b.lerp(t, .5)+Vector(bend)
        self.tube([b, m, t], [(r, r*flat), (r*.72, r*.72*flat), (r*.04, r*.04)], color, n, hull, smooth, cols=cols)

    def chunk(self, center, size, color, seed, chops=5, tilt=.05, chop=.28, yaw=0, hull=.032, ink=.024,
              hatch=2, cracks=1, jitter=.08, taper=0.0):
        """Rough-cut stone: a box sliced by random planes, then inked along its edges."""
        r = random.Random(seed); sx, sy, sz = [s/2 for s in size]
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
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
        for _ in range(chops):
            n = Vector((r.choice((-1, 1))*r.uniform(.5, 1)/size[0], r.choice((-1, 1))*r.uniform(.5, 1)/size[1], r.uniform(-.1, 1)/size[2]))
            if r.random() < .3: n[r.randrange(2)] = 0
            n.normalize(); reach = abs(n.x)*sx+abs(n.y)*sy+abs(n.z)*sz
            planes.append((n*reach*(1-r.uniform(.4, 1)*chop), n))
        for p, n in planes:
            g = bm.verts[:]+bm.edges[:]+bm.faces[:]
            res = bmesh.ops.bisect_plane(bm, geom=g, plane_co=p, plane_no=n, clear_outer=True, dist=1e-5)
            e = [x for x in res["geom_cut"] if isinstance(x, bmesh.types.BMEdge)]
            if e: bmesh.ops.contextual_create(bm, geom=e)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.012)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        X = Matrix.Translation(Vector(center)+Vector((0, 0, sz))) @ Matrix.Rotation(yaw, 4, 'Z')
        bm.transform(X); bm.normal_update(); bm.verts.index_update()
        V = [v.co.copy() for v in bm.verts]; F = [[v.index for v in f.verts] for f in bm.faces]
        cols = [shade(color, 1+r.uniform(-jitter, jitter)-(.10 if f.normal.z < .5 else 0)) for f in bm.faces]
        self.mesh(V, F, cols, False, hull)
        for e in bm.edges:
            if CAM is not None and all(f.normal.dot(CAM) > .5 for f in e.link_faces): continue
            if len(e.link_faces) == 2 and e.calc_face_angle(0) > .12 and max(v.co.z for v in e.verts) > .03+center[2]:
                a, b = e.verts[0].co, e.verts[1].co
                if (b-a).length > .07:
                    self.stroke([a, b], ink*r.uniform(.6, 1.15), .006, gap=.04 if r.random() < .5 else 0)
        for f in bm.faces:
            if f.calc_area() < .12 or f.normal.z < -.2 or CAM is not None and f.normal.dot(CAM) > .5: continue
            c = f.calc_center_median(); n = f.normal
            u = Vector((1, 0, 0)) if abs(n.z) > .5 else Vector((-n.y, n.x, 0)).normalized()
            u = (u-n*u.dot(n)).normalized(); w = n.cross(u)
            rad = math.sqrt(f.calc_area())*.5
            if n.z > .5 or r.random() < .35:
                for _ in range(hatch):
                    d = (u*.75+w*.62).normalized(); s = d.cross(n)
                    o = c+u*r.uniform(-.5, .5)*rad+w*r.uniform(-.5, .5)*rad; L = rad*r.uniform(.18, .45)
                    for k in range(r.randint(2, 4)):
                        q = o+s*k*.055+d*r.uniform(-.05, .05)+n*.004; l = L*r.uniform(.6, 1.1)
                        self.stroke([q-d*l*.5, q+d*l*.5], .0085, .003, .5)
            if r.random() < .55*cracks:      # crack from an edge towards the centre
                ed = r.choice(f.edges[:]); p = ed.verts[0].co.lerp(ed.verts[1].co, r.uniform(.3, .7))
                pts = [p+n*.004]
                for k in range(3):
                    p = p.lerp(c, .33)+(u*r.uniform(-1, 1)+w*r.uniform(-1, 1))*rad*.13; pts.append(p+n*.004)
                self.stroke(pts, .016, .004, .8)
        foot = [(v.x, v.y) for v in V]; bm.free(); return V, F, foot

    def quadstrip(self, pts, width, color, normal=(0, 0, 1), closed=False, mat="glow", lift=0.0):
        """Flat painted line of constant width lying on a surface."""
        N = Vector(normal).normalized(); P = [Vector(p)+N*lift for p in pts]; n = len(P); V, F = [], []
        for i, p in enumerate(P):
            a = P[(i-1) % n] if closed or i else p; b = P[(i+1) % n] if closed or i < n-1 else p
            d1 = (p-a).normalized() if (p-a).length else (b-p).normalized()
            d2 = (b-p).normalized() if (b-p).length else d1
            s1, s2 = N.cross(d1), N.cross(d2); m = (s1+s2).normalized(); k = 1/max(.4, m.dot(s1))
            V += [p-m*width*k/2, p+m*width*k/2]
        for i in range(n if closed else n-1):
            j = (i+1) % n; F.append([i*2, j*2, j*2+1, i*2+1])
        self.mesh(V, F, color, False, 0, mat)

    def build(self, name, parent=None, loc=(0, 0, 0)):
        me = bpy.data.meshes.new(name); me.from_pydata(self.V, [], self.F)
        for m in MATS: me.materials.append(bpy.data.materials[m])
        me.polygons.foreach_set("material_index", self.M); me.polygons.foreach_set("use_smooth", self.S)
        lv = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", lv)
        for nm, src in (("UVMap", self.UV), ("UV2", self.UV2)):
            l = me.uv_layers.new(name=nm); l.data.foreach_set("uv", np.array(src, 'f')[lv].ravel())
        ca = me.color_attributes.new("Col", 'FLOAT_COLOR', 'CORNER')
        cnt = np.array([len(f) for f in self.F]); col = np.c_[np.array(self.C, 'f'), np.ones(len(self.F), 'f')]
        ca.data.foreach_set("color", np.repeat(col, cnt, axis=0).ravel()); me.color_attributes.active_color = ca
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.parent = parent; o.location = loc
        return o

def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_yup=True, export_vertex_color='ACTIVE',
        export_normals=True, export_texcoords=True, export_materials='EXPORT', export_animations=False, export_apply=False)
