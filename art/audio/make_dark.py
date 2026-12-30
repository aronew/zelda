"""The sounds of the dark: its steps, its voice, the beak, a heart, and the fire at the end. Same tools as make_sfx.py."""
import os, numpy as np, wave
from scipy.signal import butter, sosfilt
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/dark"); R = 32000; g = np.random.default_rng(11); os.makedirs(O, exist_ok=True)
def t(d): return np.arange(int(R*d))/R
def n(d): return g.standard_normal(int(R*d))
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], 'band', fs=R, output='sos'), x)
def lp(x, f): return sosfilt(butter(2, f, 'low', fs=R, output='sos'), x)
def env(d, a=.004, k=8.): T = t(d); return np.minimum(T/a, 1)*np.exp(-T*k)
def sweep(d, f0, f1, k=6.): T = t(d); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-T*k))/R)
def hall(x, wet=.5, size=1.0, tail=1.6):
    """A big empty place: a few late echoes, each duller than the last."""
    y = np.r_[x, np.zeros(int(R*tail))]; out = y.copy()
    for k, (dl, a) in enumerate(((.083, .5), (.137, .42), (.211, .36), (.307, .28), (.443, .21), (.619, .15), (.853, .10))): m = int(R*dl*size); e = np.zeros_like(y); e[m:] = y[:-m]; out += wet*a*lp(e, 2600/(1+k*.55))
    return out
def save(name, x, v=.8, loop=False):
    x = np.tanh(x/np.abs(x).max()*1.3)/np.tanh(1.3)*v; f = min(400, len(x)//4)
    if not loop: x[-f:] *= np.linspace(1, 0, f)
    with wave.open(f"{O}/{name}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
def seam(x, f): m = int(R*f); y = x[:-m].copy(); w = np.linspace(0, 1, m); y[:m] = y[:m]*np.sqrt(w)+x[-m:]*np.sqrt(1-w); return y
d = .5; save("thud", hall(1.5*sweep(d, 96, 30, 16)*env(d, .002, 9)+.5*lp(n(d), 420)*env(d, .002, 18)+.25*bp(n(d), 900, 3600)*env(d, .003, 38), .5, .8, .9), .85)
d = 2.6; T = t(d); f = 74+34*np.sin(np.pi*T/d)**2+3*np.sin(2*np.pi*5.1*T); v = sum(np.sin(2*np.pi*np.cumsum(f*k)/R+k)/k**1.15 for k in range(1, 9)); e = np.sin(np.pi*T/d)**1.4; save("moan", hall((v*.8+.5*bp(n(d), 180, 620)*(.6+.4*np.sin(2*np.pi*23*T)))*e, .9, 1.5, 2.6), .7)
d = 1.0; T = t(d); f = 430*np.exp(-T*.9)+190; v = np.tanh(2.5*sum(np.sin(2*np.pi*np.cumsum(f*k*(1+.012*np.sin(2*np.pi*31*T)))/R)/k for k in (1, 2, 3, 5))); save("hiss", hall((.55*v*np.minimum(1, T/.05)*np.exp(-T*3.0)+.8*bp(n(d), 1100, 5200)*np.minimum(1, T/.12)*np.exp(-T*3.4)), .6, 1.1, 1.4), .6)
d = 1.6; T = t(d); f = 620-300*(T/d)+70*np.sin(2*np.pi*6.5*T); v = np.tanh(4*sum(np.sin(2*np.pi*np.cumsum(f*k)/R)/k for k in (1, 1.5, 2, 3))); save("shriek", hall((v*.6+.6*bp(n(d), 1400, 6500))*np.minimum(1, T/.03)*np.exp(-T*1.5)*(.65+.35*np.sin(2*np.pi*38*T)), .7, 1.4, 2.0), .72)
d = .7; save("stab", 1.2*sweep(d, 190, 34, 18)*env(d, .001, 7)+.9*bp(n(d), 700, 4200)*env(d, .001, 30)+.5*bp(n(d), 2200, 8000)*env(d, .001, 60)+.35*lp(n(d), 300)*env(d, .01, 6), .95)
d = .5; T = t(d); save("snuff", bp(n(d), 700, 3600)*np.minimum(1, T/.015)*np.exp(-T*11)+.35*sweep(d, 420, 110, 12)*env(d, .01, 12), .45)
d = 1.9; T = t(d); b = lambda o: np.where(T > o, np.sin(2*np.pi*np.cumsum(38+34*np.exp(-np.maximum(0, T-o)*26))/R)*np.exp(-np.maximum(0, T-o)*15)*np.minimum(1, np.maximum(0, T-o)/.004), 0); save("heart", b(.02)+.72*b(.33)+b(.97)+.72*b(1.28), .8, True)
d = 16; T = t(d); x = sum(a*np.sin(2*np.pi*f*T+p+.6*np.sin(2*np.pi*T/q)) for f, a, p, q in ((41, 1, 0, 8), (61.6, .5, 1, 5.33), (82.3, .32, 2, 16), (92.5, .20, .4, 4)))*(.7+.3*np.sin(2*np.pi*T/8))+1.2*bp(n(d), 60, 190)*(.6+.4*np.sin(2*np.pi*T/5.33+2)); save("drone", seam(x, 1.0), .5, True)
d = .9; T = t(d); save("beak", hall(sum(bp(n(d), 900, 3400)*np.where(T > o, np.exp(-np.maximum(0, T-o)*90), 0)*a for o, a in ((.0, 1), (.09, .7), (.17, .85), (.24, .6), (.33, .4))), .8, 1.0, 1.0), .5)
d = 3.0; T = t(d); save("coo", hall(sum(np.sin(2*np.pi*np.cumsum((92+9*np.sin(np.pi*T/d))*k)/R)/k**1.6 for k in range(1, 6))*(.55+.45*np.sin(2*np.pi*17*T))*np.sin(np.pi*T/d)**1.2, .8, 1.5, 2.2), .55)
d = 14; T = t(d); x = np.zeros_like(T)
for o, f, a in ((0, 73.42, 1), (0, 110, .8), (.8, 146.83, .8), (1.9, 220, .7), (3.2, 293.66, .6), (4.6, 369.99, .5), (6.2, 440, .42), (7.8, 587.33, .30), (9.0, 739.99, .20)):
    u = np.maximum(0, T-o); e = np.minimum(1, u/1.8)*np.minimum(1, (d-T)/4.0)
    for det in (-.0025, 0, .003): x += a*e*(np.sin(2*np.pi*f*(1+det)*u)+.35*np.sin(4*np.pi*f*(1+det)*u+.5)+.12*np.sin(6*np.pi*f*u))*(1+.08*np.sin(2*np.pi*4.6*u+f))
save("dawn", hall(x, .7, 1.6, 3.0), .75)
print("OK dark sounds")
