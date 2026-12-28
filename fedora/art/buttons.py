# blender -b -noaudio -P buttons.py -- OUT.png SIZE SAMPLES KIND      one rendered dock button (KIND: cube apps term files close keys)
import bpy, sys, math, random
from mathutils import Vector
out, size, samples, kind = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
def mat(name, color, rough, metal=0.0, trans=0.0, ior=1.45, emit=None, strength=0.0, coat=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    for k, v in (('Base Color', (*color, 1)), ('Roughness', rough), ('Metallic', metal), ('Transmission Weight', trans),
                 ('IOR', ior), ('Coat Weight', coat), ('Emission Strength', strength)):
        b.inputs[k].default_value = v
    if emit: b.inputs['Emission Color'].default_value = (*emit, 1)
    return m
def add(o, m=None, smooth=True):
    if m: o.data.materials.append(m)
    if smooth and o.type == 'MESH':
        for p in o.data.polygons: p.use_smooth = True
    return o

# tile: rounded slab covered in small overlapping scales
def tile(w, h, z, bevel, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, z)); o = bpy.context.object
    o.scale = (w, w, h); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    md = o.modifiers.new('b', 'BEVEL'); md.width = bevel; md.segments = 24
    return add(o, m)
rim = mat('rim', (0.10, 0.22, 0.38), 0.18, metal=1.0, coat=1.0)
tile(2.0, 0.28, 0.0, 0.13, rim)
skin = mat('skin', (0.012, 0.03, 0.055), 0.28, coat=0.6)
tile(1.84, 0.10, 0.13, 0.045, skin)
random.seed(sum(map(ord, kind)))
# kind: (surface, four colours dark to bright, symbol colour)
LOOK = {
 'cube':  ('eye',   [(0.050,0.002,0.002),(0.22,0.006,0.004),(0.45,0.02,0.006),(0.60,0.10,0.01)], (1.0,0.85,0.75)),
 'apps':  ('frog',  [(0.004,0.030,0.004),(0.020,0.12,0.006),(0.09,0.30,0.012),(0.33,0.45,0.02)], (0.93,1.0,0.80)),
 'term':  ('scale', [(0.006,0.016,0.035),(0.012,0.055,0.105),(0.040,0.19,0.25),(0.075,0.045,0.20)], (0.80,0.93,1.0)),
 'files': ('scale', [(0.018,0.007,0.002),(0.11,0.045,0.008),(0.36,0.17,0.025),(0.60,0.42,0.16)], (1.0,0.93,0.78)),
 'close': ('gecko', [(0.012,0.006,0.004),(0.30,0.07,0.004),(0.62,0.22,0.01),(0.75,0.55,0.34)], (1.0,0.012,0.022)),
 'keys':  ('thorn', [(0.003,0.018,0.012),(0.008,0.07,0.035),(0.03,0.22,0.08),(0.20,0.40,0.10)], (0.82,1.0,0.90)),
}
surface, colours, ink = LOOK[kind]
mats = [mat(f's{i}', c, 0.18 if surface in ('eye', 'frog') else 0.32, metal=0.55 if surface == 'scale' else 0.1, coat=1.0)
        for i, c in enumerate(colours)]

def proto(shape):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=1); o = bpy.context.object; d = o.data
    for v in d.vertices:
        x, y, z = v.co
        if shape == 'scale':                       # pointed, with a ridge and fine grain
            x *= 1 - 0.55 * max(0, -y) ** 1.6
            if z > 0: z = z * 0.55 + 0.30 * math.exp(-(x / 0.13) ** 2) * (1 - y * y) + 0.012 * math.sin(x * 37) * math.sin(y * 29)
        elif shape == 'thorn' and z > 0:           # a leaf-like plate with a spine
            z = z * 0.45 + 0.9 * math.exp(-((x * x + (y - 0.3) ** 2) / 0.05)) + 0.02 * math.sin(x * 25) * math.sin(y * 23)
        elif shape == 'gecko' and z > 0:           # a grainy bead
            z = z * 0.85 + 0.035 * math.sin(x * 19) * math.sin(y * 17)
        v.co = (x, y, z)
    for f in d.polygons: f.use_smooth = True
    bpy.data.objects.remove(o); return d
base = proto(surface)
meshes = []
for m in mats:
    d = base.copy(); d.materials.clear(); d.materials.append(m); meshes.append(d)

def put(x, y, z, sx, sy, sz, k, rx=0.0, rz=0.0):
    o = bpy.data.objects.new('b', meshes[k]); S.collection.objects.link(o)
    o.location = (x, y, z); o.scale = (sx, sy, sz); o.rotation_euler = (rx, 0, rz)
def inside(x, y, m=0.74): return max(abs(x), abs(y)) <= m and not (abs(x) > m - 0.14 and abs(y) > m - 0.14)
def pick(x, y):
    b = math.sin(x * 2.9 - y * 2.3) + 0.6 * math.sin(x * 4.3 + y * 3.7) + random.uniform(-.35, .35)
    return 0 if b < -0.55 else 1 if b < 0.3 else 2 if b < 0.95 else 3

if surface in ('scale', 'thorn'):
    step = 0.25
    for r in range(-7, 8):
        for c in range(-5, 6):
            x = c * step + (r % 2) * step / 2; y = r * step * 0.56
            if not inside(x, y): continue
            s = step * random.uniform(0.55, 0.62)
            put(x, y, 0.19, s, s * 1.3, s * 0.55, pick(x, y), math.radians(-17), x * 0.14 + random.uniform(-.08, .08))
elif surface == 'eye':
    step = 0.165
    for r in range(-7, 8):
        for c in range(-6, 7):
            x = c * step + (r % 2) * step / 2; y = r * step * 0.866
            if inside(x, y, 0.78): put(x, y, 0.17 + 0.10 * max(0, 1 - x * x - y * y), step * .53, step * .53, step * .42, pick(x, y))
else:                                              # frog and gecko: crowded beads of mixed size
    placed = []
    for i in range(7000):
        x, y = random.uniform(-.8, .8), random.uniform(-.8, .8)
        r = random.choice((.13, .11, .085) if i < 250 else (.075, .055, .04))
        if not inside(x, y, 0.82 - r * 0.6) or any((x - a) ** 2 + (y - b) ** 2 < (0.82 * (r + q)) ** 2 for a, b, q in placed): continue
        placed.append((x, y, r)); put(x, y, 0.17, r, r, r * 0.65, pick(x, y))

glass = mat('glyph', ink, 0.04, trans=0.35, emit=ink, strength=0.55, coat=1.0)
dark = mat('under', (0.004, 0.006, 0.010), 0.15, coat=1.0)
def stroke(pts, z, r, m, closed=False):
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 10; cu.use_fill_caps = True
    sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1); sp.use_cyclic_u = closed
    for i, (x, y) in enumerate(pts): sp.points[i].co = (x, y, z, 1)
    o = bpy.data.objects.new('t', cu); S.collection.objects.link(o); cu.materials.append(m)
    for x, y in pts:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z), segments=32, ring_count=16); add(bpy.context.object, m)
def line(pts, closed=False, r=0.078):
    stroke(pts, 0.31, r * 1.6, dark, closed); stroke(pts, 0.41, r, glass, closed)
if kind == 'term':
    line([(-0.45, 0.34), (-0.08, 0.02), (-0.45, -0.30)]); line([(0.08, -0.33), (0.48, -0.33)])
elif kind == 'close':
    line([(-0.36, 0.36), (0.36, -0.36)], r=0.095); line([(-0.36, -0.36), (0.36, 0.36)], r=0.095)
elif kind == 'files':
    line([(-0.50, -0.34), (-0.50, 0.36), (-0.16, 0.36), (-0.02, 0.22), (0.50, 0.22), (0.50, -0.34)], True)
elif kind == 'cube':
    h = [(0.56 * math.cos(math.radians(a)), 0.56 * math.sin(math.radians(a))) for a in (90, 150, 210, 270, 330, 30)]
    line(h, True, 0.062)
    for p in (h[1], h[3], h[5]): line([(0, 0), p], r=0.062)
elif kind == 'apps':
    for x in (-0.34, 0, 0.34):
        for y in (-0.34, 0, 0.34): line([(x, y), (x + 0.001, y)], r=0.092)
elif kind == 'keys':
    line([(-0.56, -0.34), (-0.56, 0.34), (0.56, 0.34), (0.56, -0.34)], True, 0.06)
    for x in (-0.30, 0, 0.30): line([(x, 0.10), (x + 0.001, 0.10)], r=0.058)
    line([(-0.28, -0.13), (0.28, -0.13)], r=0.055)

water = mat('water', (0.92, 0.97, 1.0), 0.0, trans=1.0, ior=1.33)
for x, y, r in ((0.60, 0.58, .15), (-0.66, -0.60, .10), (0.66, -0.64, .065)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, 0.27 + r * 0.2), segments=48, ring_count=24)
    o = add(bpy.context.object, water); o.scale = (1, 1.08, 0.7); o.visible_shadow = False

def light(loc, energy, color, size_):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = energy; l.color = color; l.size = size_
    o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.location = loc
    o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
light((-1.3, 1.1, 1.5), 9, (1, 1, 1), 0.18)
light((-2.2, 2.0, 2.2), 120, (1.0, 0.96, 0.92), 1.2)
light((2.6, -0.6, 1.0), 60, (0.45, 0.35, 1.0), 0.8)
light((0.4, -2.6, 1.4), 35, (0.3, 0.8, 1.0), 1.5)
S.world = bpy.data.worlds.new('w'); S.world.use_nodes = True
bg = S.world.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (0.05, 0.08, 0.14, 1); bg.inputs['Strength'].default_value = 1.0
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = 2.2
co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); co.location = (0, -1.1, 4); co.rotation_euler = (math.atan2(1.1, 4), 0, 0); S.camera = co
S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'; S.cycles.samples = int(samples); S.cycles.use_denoising = True
S.render.resolution_x = S.render.resolution_y = int(size); S.render.film_transparent = True
S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'
S.render.filepath = out; bpy.ops.render.render(write_still=True)
