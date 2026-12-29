"""The game camera, so art can be placed by pixel position in the 1672x941 reference."""
import math
PITCH, FOV, DIST, W, H = math.radians(47), math.radians(32), 16.9, 1672, 941
def cam():   # Blender axes
    return (0.0, -DIST*math.cos(PITCH), DIST*math.sin(PITCH))
def ray(px, py):
    t = math.tan(FOV/2); x = (px-W/2)/(H/2)*t; y = -(py-H/2)/(H/2)*t
    f = (0, math.cos(PITCH), -math.sin(PITCH)); u = (0, math.sin(PITCH), math.cos(PITCH))
    d = (x, f[1]+u[1]*y, f[2]+u[2]*y); l = math.sqrt(sum(v*v for v in d)); return tuple(v/l for v in d)
def ground(px, py, z=0.0):
    o, d = cam(), ray(px, py); t = (z-o[2])/d[2]; return (o[0]+d[0]*t, o[1]+d[1]*t, z)
