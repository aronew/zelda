"""The fog that lies on Hell's ground: how thick (alpha) and what light is in it. The graveyard paints its own (build_yard.py).
python art/blender/fogmap.py   ->  assets/hell/fog.png, from assets/models/hell.json, and assets/yard/noise.png, the waves in all fog"""
import os, json, base64, numpy as np, cv2
def hx(h): return np.array([int(h[i:i+2], 16) for i in (1, 3, 5)])/255
def sm(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def hell(out):
    d = json.load(open(os.path.join(out, "models/hell.json"))); q = d["q"]; w, h = d["size"][0]*q, d["size"][1]*q; e = (np.frombuffer(base64.b64decode(d["edge"]), np.uint8).reshape(h, w).astype(float)-128)/32
    X, Z = np.meshgrid((np.arange(w)+.5)/q, (np.arange(h)+.5)/q); m = d["mark"]; thick = .62*sm(-1.7, .5, e)*(1-.35*sm(1.2, 3.0, e))          # it lies on the stone, hangs over the edge, and thins out where there is much room to walk
    cold = sm(33, 17, Z)*(1-sm(33, 38, X)); c = hx("#3a2528")*np.ones((h, w, 3)); rim = (1-sm(-.4, 1.3, e))[..., None]*.75; c = c*(1-rim)+hx("#7a2c16")*rim
    for x, _, z, s in d["flames"]: k = (np.clip(1-np.hypot(X-x, Z-z)/(3.2*s), 0, 1)**1.5*.8)[..., None]; c = c*(1-k)+hx("#a04a1c")*k
    c = c*(1-cold[..., None])+hx("#2b3a52")*cold[..., None]; thick *= 1+.35*cold
    for n, r in (("stall", 3.2), ("devil", 0)):
        a = m.get(n); a = a.get("at") if isinstance(a, dict) else a
        if a and r: thick *= .35+.65*sm(r*.6, r*1.5, np.hypot(X-a[0], Z-a[1]))          # the counter stays easy to read
    img = np.dstack([c, np.clip(thick, 0, 1)]); img[0], img[-1], img[:, 0], img[:, -1] = 0, 0, 0, 0; cv2.imwrite(os.path.join(out, "hell/fog.png"), (np.clip(img, 0, 1)*255).astype(np.uint8)[..., [2, 1, 0, 3]])
def waves(out, n=512):
    """Red: torn, three sizes of waves over each other. Green and blue: slow. It repeats without a seam."""
    r = np.random.default_rng(9)
    def v(c):
        g = r.random((c, c)); x = np.arange(n)*c/n; i = x.astype(int); f = x-i; f = f*f*(3-2*f); j = (i+1) % c; a, b, d, e = g[np.ix_(i, i)], g[np.ix_(i, j)], g[np.ix_(j, i)], g[np.ix_(j, j)]; X, Y = f[None, :], f[:, None]; return (a*(1-X)+b*X)*(1-Y)+(d*(1-X)+e*X)*Y
    im = np.dstack([v(16), v(16), v(16)*.56+v(42)*.29+v(99)*.15]); cv2.imwrite(os.path.join(out, "yard/noise.png"), (im*255+r.random((n, n, 1))).clip(0, 255).astype(np.uint8))
if __name__ == "__main__": waves(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets")); hell(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets")); print("OK fog of Hell")
