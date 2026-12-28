# blender -b -noaudio -P topbar.py -- OUT.png WIDTH HEIGHT SAMPLES      the top bar as one wet scaled strip
import bpy, sys, math, random
from mathutils import Vector
out, W, H, samples = sys.argv[sys.argv.index('--') + 1:]
W, H = int(W), int(H)
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
random.seed(7)
UW = 12.9; UH = UW * H / W                      # scene size, one unit = 84 px

def mat(name, color, rough, metal=0.0, trans=0.0, ior=1.45, coat=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    for k, v in (('Base Color', (*color, 1)), ('Roughness', rough), ('Metallic', metal),
                 ('Transmission Weight', trans), ('IOR', ior), ('Coat Weight', coat)):
        b.inputs[k].default_value = v
    return m

bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 0)); o = bpy.context.object
o.scale = (UW + 1, UH + 1, 1); o.data.materials.append(mat('bed', (0.003, 0.006, 0.012), 0.35))

# one pointed scale with a ridge, the same shape as the dock's Term and Files buttons
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1); o = bpy.context.object; base = o.data
for v in base.vertices:
    x, y, z = v.co
    x *= 1 - 0.55 * max(0, -y) ** 1.6
    if z > 0: z = z * 0.55 + 0.30 * math.exp(-(x / 0.13) ** 2) * (1 - y * y)
    v.co = (x, y, z)
for f in base.polygons: f.use_smooth = True
bpy.data.objects.remove(o)
def shade(c, rough=0.3, metal=0.55, coat=1.0):
    d = base.copy(); d.materials.clear(); d.materials.append(mat('s', c, rough, metal=metal, coat=coat)); return d
# dim near the clock and battery so the text stays readable, brighter in the empty stretches
dim = [shade(c, 0.55, 0.2, 0.0) for c in ((0.004, 0.010, 0.022), (0.006, 0.018, 0.038), (0.010, 0.028, 0.055))]
lit = [shade(c) for c in ((0.012, 0.055, 0.105), (0.040, 0.190, 0.250), (0.075, 0.045, 0.200))]

step = 0.34
cols, rows = int(UW / step) + 2, int(UH / (step * 0.56)) + 2
for r in range(-rows // 2, rows // 2 + 1):
    for c in range(-cols // 2, cols // 2 + 1):
        x = c * step + (r % 2) * step / 2; y = r * step * 0.56
        e = abs(x) / (UW / 2)                    # 0 in the middle, 1 at the sides
        glow = math.exp(-((e - 0.23) / 0.09) ** 2)
        m = random.choice(lit) if random.random() < glow else random.choice(dim)
        s = step * random.uniform(0.55, 0.62)
        o = bpy.data.objects.new('s', m); S.collection.objects.link(o)
        o.location = (x, y, 0.03); o.scale = (s, s * 1.3, s * 0.5)
        o.rotation_euler = (math.radians(-17), 0, x * 0.03 + random.uniform(-.08, .08))

# blue metal lip along the bottom edge, like the rim of the dock buttons
bpy.ops.mesh.primitive_cylinder_add(radius=0.045, depth=UW + 1, vertices=64,
                                    location=(0, -UH / 2 + 0.05, 0.14), rotation=(0, math.pi / 2, 0))
o = bpy.context.object; o.data.materials.append(mat('rim', (0.10, 0.22, 0.38), 0.18, metal=1.0))
for p in o.data.polygons: p.use_smooth = True

water = mat('water', (0.92, 0.97, 1.0), 0.0, trans=1.0, ior=1.33, coat=0.0)
for px, py, r in ((268, 52, .11), (292, 34, .05), (392, 24, .065), (712, 56, .13), (690, 30, .045), (806, 28, .07)):
    x = (px / 1084 - 0.5) * UW; y = (0.5 - py / 84) * UH
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, 0.13 + r * 0.25), segments=48, ring_count=24)
    o = bpy.context.object; o.data.materials.append(water); o.scale = (1, 1.08, 0.7); o.visible_shadow = False
    for p in o.data.polygons: p.use_smooth = True

def light(loc, energy, color, size_):
    l = bpy.data.lights.new('l', 'AREA'); l.energy = energy; l.color = color; l.size = size_
    o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.location = loc
    o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
light((-4.0, 1.5, 2.0), 70, (1.0, 0.96, 0.92), 1.0)
light((4.0, 1.0, 1.6), 90, (0.45, 0.35, 1.0), 1.2)
light((0.0, -2.0, 1.4), 45, (0.3, 0.8, 1.0), 4.0)
S.world = bpy.data.worlds.new('w'); S.world.use_nodes = True
bg = S.world.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (0.05, 0.08, 0.14, 1)
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = UW
co = bpy.data.objects.new('c', cam); S.collection.objects.link(co); co.location = (0, 0, 5); S.camera = co
S.render.engine = 'CYCLES'; S.cycles.device = 'CPU'; S.cycles.samples = int(samples); S.cycles.use_denoising = True
S.render.resolution_x = W; S.render.resolution_y = H
S.view_settings.view_transform = 'AgX'; S.view_settings.look = 'AgX - Medium High Contrast'
S.render.filepath = out; bpy.ops.render.render(write_still=True)
