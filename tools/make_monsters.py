"""Kodla çizilen canavarları Blender'da low-poly modelleyip sprite kareleri olarak render eder.

Kullanım (Blender 5.0):
  blender -b --factory-startup -P tools/make_monsters.py -- [tür ...]
Tür verilmezse hepsi render edilir. Çıktı:
  assets/karakterler/blender_canavarlar/<tür>/{idle0-3,walk0-5,attack0-2}.png

Birim: 1 Blender birimi = canavarın oyundaki yarıçapı. Kamera ortografik, ORTHO yarıçap genişliğinde
kare görür; zemindeki (0,0,0) noktası karenin (0.5, 0.85) noktasına düşer. Canavar sağa (+X) bakar
ve kameraya biraz döner; oyun sola giderken yatay aynalar (scripts/blender_monsters.gd).
Görünüm: düz renk bantlı toon gölgelendirme + ters kabuk (inverted hull) dış çizgisi.
Kurtlar, varsa assets/_indirilen/modeller/wolf_lowpoly.blend modelinin animasyonlarından render edilir.
"""
import math
import os
import sys

import bmesh
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "karakterler", "blender_canavarlar")
## Hazır low-poly kurt (iskeletli, animasyonlu). Lisansı belirsiz olduğu için repoda değil:
## assets/_indirilen/ git'e kapalıdır. Dosya yoksa kurtlar kodla kurulan modelle render edilir.
WOLF_BLEND = os.path.join(ROOT, "assets", "_indirilen", "modeller", "wolf_lowpoly.blend")
ORTHO = 4.5  # varsayılan; büyük canavarlar MONSTERS tablosunda kendi değerini verir
FOOT = (0.5, 0.85)
ELEV = math.radians(24.0)  # oyundaki gölge elipsi (1 : 0.4) ile aynı bakış açısı
POSES = {"idle": 4, "walk": 6, "attack": 3}
TAU = math.tau

_mats = {}
REST = {}
OUTLINE = 0.1
OUTLINE_COL = (0.1, 0.08, 0.09)


# --- Sahne ---

def srgb(c):
    def f(x):
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]), 1.0)


def setup_scene(res):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    REST.clear()
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    sc.eevee.taa_render_samples = 32
    world = bpy.data.worlds.new("dunya")
    sc.world = world
    if world.node_tree:
        for n in world.node_tree.nodes:
            if n.type == "BACKGROUND":
                n.inputs["Strength"].default_value = 0.0
    cam_data = bpy.data.cameras.new("kamera")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ORTHO
    cam_data.clip_end = 200.0
    cam = bpy.data.objects.new("kamera", cam_data)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.rotation_euler = (math.pi / 2 - ELEV, 0.0, 0.0)
    m = cam.rotation_euler.to_matrix()
    fwd = m @ Vector((0, 0, -1))
    up = m @ Vector((0, 1, 0))
    cam.location = -fwd * 60.0 + up * ((FOOT[1] - 0.5) * ORTHO)
    sun_data = bpy.data.lights.new("gunes", "SUN")
    sun_data.energy = math.pi
    sun_data.use_shadow = False
    sun = bpy.data.objects.new("gunes", sun_data)
    sc.collection.objects.link(sun)
    to_light = Vector((-0.45, -0.65, 0.62)).normalized()  # kameranın sol üstünden
    sun.rotation_euler = to_light.to_track_quat("Z", "Y").to_euler()
    return sc, cam


def toon(rgb):
    key = ("toon",) + tuple(round(x, 3) for x in rgb)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("toon")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    d = nt.nodes.new("ShaderNodeBsdfDiffuse")
    d.inputs["Color"].default_value = (1, 1, 1, 1)
    s2r = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    e = nt.nodes.new("ShaderNodeEmission")
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    cr = ramp.color_ramp
    cr.interpolation = "CONSTANT"
    shadow = (rgb[0] * 0.56, rgb[1] * 0.58, min(1.0, rgb[2] * 0.7 + 0.05))
    hi = tuple(min(1.0, x * 1.1 + 0.04) for x in rgb)
    cr.elements[0].position = 0.0
    cr.elements[0].color = srgb(shadow)
    cr.elements[1].position = 0.28
    cr.elements[1].color = srgb(rgb)
    el = cr.elements.new(0.86)
    el.color = srgb(hi)
    nt.links.new(d.outputs[0], s2r.inputs[0])
    nt.links.new(s2r.outputs["Color"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], e.inputs["Color"])
    nt.links.new(e.outputs[0], o.inputs["Surface"])
    _mats[key] = m
    return m


def glow(rgb):
    key = ("glow",) + tuple(round(x, 3) for x in rgb)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new("isik")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e = nt.nodes.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = srgb(rgb)
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], o.inputs["Surface"])
    _mats[key] = m
    return m


def outline_mat():
    key = ("outline",)
    if key in _mats:
        return _mats[key]
    m = glow(OUTLINE_COL).copy()
    m.name = "cizgi"
    m.use_backface_culling = True
    _mats[key] = m
    return m


def holdout():
    m = bpy.data.materials.new("su_kesimi")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    h = nt.nodes.new("ShaderNodeHoldout")
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(h.outputs[0], o.inputs["Surface"])
    return m


# --- Geometri ---

def joint(name, parent, loc, rot=(0, 0, 0)):
    j = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(j)
    j.parent = parent
    j.location = loc
    j.rotation_euler = rot
    REST[name] = (j, Vector(loc), Euler(rot))
    return j


def reset_pose():
    for j, loc, rot in REST.values():
        j.location = loc
        j.rotation_euler = rot


def _prim(kind):
    bm = bmesh.new()
    if kind == "sphere":
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=1.0)
    elif kind == "cyl":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=1.0, radius2=1.0, depth=2.0)
    elif kind == "cone":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=1.0, radius2=0.0, depth=2.0)
    elif kind == "cube":
        bmesh.ops.create_cube(bm, size=2.0)
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.35, segments=3, affect="EDGES", profile=0.5)
    elif kind == "torus":
        _torus(bm, 1.0, 0.12)
    return bm


def _torus(bm, major, minor, seg=28, sides=8):
    rings = []
    for i in range(seg):
        a = TAU * i / seg
        c = Vector((math.cos(a), math.sin(a), 0.0))
        rings.append([bm.verts.new(c * (major + minor * math.cos(b)) + Vector((0, 0, minor * math.sin(b))))
                      for b in (TAU * k / sides for k in range(sides))])
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for k in range(sides):
            bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))


def tube_bm(pts, radii, sides=12):
    """Noktalardan geçen, yarıçapı değişen boru (kuyruk, boyun, dokunaç, yay)."""
    bm = bmesh.new()
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rings = []
    u = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        if u is None:
            ref = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
            u = d.cross(ref).normalized()
        else:
            u = (u - d * u.dot(d)).normalized()  # paralel taşıma: boru bükülmez
        v = d.cross(u)
        rings.append([bm.verts.new(p + (u * math.cos(TAU * k / sides) + v * math.sin(TAU * k / sides)) * radii[i])
                      for k in range(sides)])
    for i in range(n - 1):
        for k in range(sides):
            bm.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1])
    bm.faces.new(rings[-1])
    return bm


def _finish(name, bm, col, parent, loc, outline, is_glow, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = smooth
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = parent
    ob.location = loc
    me.materials.append(glow(col) if is_glow else toon(col))
    if outline:
        me.materials.append(outline_mat())
        mod = ob.modifiers.new("cizgi", "SOLIDIFY")
        mod.thickness = OUTLINE
        mod.offset = 1.0
        mod.use_flip_normals = True
        mod.use_rim = False
        mod.material_offset = 1
    return ob


def part(name, kind, size, loc=(0, 0, 0), rot=(0, 0, 0), col=(1, 1, 1), parent=None,
         outline=True, is_glow=False):
    bm = _prim(kind)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Euler(rot).to_matrix(), verts=bm.verts)
    return _finish(name, bm, col, parent, loc, outline, is_glow, smooth=kind != "cube")


def tube(name, pts, radii, col, parent=None, loc=(0, 0, 0), outline=True, sides=12):
    return _finish(name, tube_bm(pts, radii, sides), col, parent, loc, outline, False)


def retube(ob, pts, radii, sides=12):
    bm = tube_bm(pts, radii, sides)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(ob.data)
    bm.free()


def stick(name, col, parent, r=0.012):
    """a-b arasında konumlanan ince çubuk (yay kirişi, ok); place_stick ile yerleştirilir."""
    return part(name, "cyl", (r, r, 1.0), col=col, parent=parent, outline=False)


def place_stick(ob, a, b):
    a, b = Vector(a), Vector(b)
    ob.location = (a + b) * 0.5
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = (b - a).to_track_quat("Z", "Y")
    ob.scale = (1.0, 1.0, (b - a).length * 0.5)


def on_surface(center, radii, direction, k=0.97):
    d = Vector(direction).normalized()
    return Vector(center) + Vector((radii[0] * d.x, radii[1] * d.y, radii[2] * d.z)) * k


def hide(ob, hidden):
    ob.hide_render = hidden


# --- Ortak insansı uzuvlar ---

def limb(name, parent, loc, col, end_col, r, length, end, end_off=(0, 0, 0)):
    j = joint(name, parent, loc)
    part(name + "_p", "sphere", (r, r, length * 0.55), (0, 0, -length * 0.5), col=col, parent=j)
    part(name + "_u", "sphere", end, (end_off[0], end_off[1], -length + end_off[2]), col=end_col, parent=j)
    return j


def walk_legs(ln, lf, p, amp):
    ln.rotation_euler.y = -math.sin(p) * amp
    lf.rotation_euler.y = math.sin(p) * amp


# --- Kurt / Kar Kurdu ---

def build_wolf(fur, dark, belly, eye):
    root = joint("root", None, (0, 0, 0), (0, 0, -0.45))
    body = joint("body", root, (0, 0, 0.95))
    part("torso", "sphere", (0.92, 0.4, 0.42), (-0.12, 0, 0), col=fur, parent=body)
    part("chest", "sphere", (0.5, 0.44, 0.5), (0.48, 0, 0.04), col=fur, parent=body)
    part("saddle", "sphere", (0.78, 0.3, 0.2), (-0.15, 0, 0.27), col=dark, parent=body)
    part("bellyp", "sphere", (0.62, 0.28, 0.22), (0.05, 0, -0.22), col=belly, parent=body)
    neck = joint("neck", body, (0.7, 0, 0.25))
    part("neckp", "sphere", (0.3, 0.3, 0.38), (0, 0, 0), (0, -0.5, 0), col=fur, parent=neck)
    part("ruff", "sphere", (0.26, 0.33, 0.3), (0.05, 0, -0.12), col=tuple(min(1.0, x * 1.12) for x in fur), parent=neck)
    head = joint("head", neck, (0.2, 0, 0.3))
    part("skull", "sphere", (0.36, 0.31, 0.29), (0, 0, 0), col=fur, parent=head)
    part("snout", "sphere", (0.3, 0.16, 0.14), (0.33, 0, -0.05), col=fur, parent=head)
    part("muzzle", "sphere", (0.22, 0.13, 0.07), (0.36, 0, -0.12), col=belly, parent=head)
    part("nose", "sphere", (0.07, 0.07, 0.06), (0.62, 0, -0.02), col=(0.12, 0.1, 0.1), parent=head, outline=False)
    part("mouth_in", "sphere", (0.2, 0.09, 0.06), (0.3, 0, -0.13), col=(0.55, 0.12, 0.12), parent=head, outline=False)
    jaw = joint("jaw", head, (0.12, 0, -0.12))
    part("jawp", "sphere", (0.26, 0.12, 0.05), (0.2, 0, -0.03), col=belly, parent=jaw)
    for s in (-1, 1):
        part("ear%d" % s, "cone", (0.1, 0.07, 0.17), (-0.06, 0.16 * s, 0.32), (0.25 * s, -0.15, 0), col=dark, parent=head)
        part("eye%d" % s, "sphere", (0.055, 0.055, 0.05), (0.25, 0.17 * s, 0.08), col=eye, parent=head,
             outline=False, is_glow=True)
    tail = joint("tail", body, (-0.95, 0, 0.15))
    tube("tailp", [(0, 0, 0), (-0.28, 0, 0.1), (-0.55, 0, 0.12), (-0.82, 0, 0.0), (-0.95, 0, -0.08)],
         [0.09, 0.16, 0.16, 0.11, 0.04], fur, parent=tail)
    legs = {}
    for side, y in (("n", -0.22), ("f", 0.22)):
        c = fur if side == "n" else dark
        fl = joint("front_" + side, body, (0.55, y, -0.15))
        tube("front_%s_p" % side, [(0, 0, 0.12), (0, 0, -0.35), (0.03, 0, -0.78)], [0.16, 0.1, 0.08], c, parent=fl)
        part("front_%s_paw" % side, "sphere", (0.13, 0.09, 0.06), (0.08, 0, -0.8), col=c, parent=fl)
        hl = joint("hind_" + side, body, (-0.6, y, -0.1))
        tube("hind_%s_p" % side, [(0, 0, 0.14), (0.12, 0, -0.25), (-0.08, 0, -0.55), (-0.02, 0, -0.83)],
             [0.21, 0.13, 0.08, 0.07], c, parent=hl)
        part("hind_%s_paw" % side, "sphere", (0.13, 0.09, 0.06), (0.04, 0, -0.85), col=c, parent=hl)
        legs[side] = (fl, hl)

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        if kind == "walk":
            a = 0.55
            legs["n"][0].rotation_euler.y = -math.sin(p) * a
            legs["f"][1].rotation_euler.y = -math.sin(p) * a
            legs["f"][0].rotation_euler.y = math.sin(p) * a
            legs["n"][1].rotation_euler.y = math.sin(p) * a
            body.location.z += 0.05 * math.cos(2 * p)
            head.rotation_euler.y = 0.06 * math.sin(2 * p)
            tail.rotation_euler.z = 0.3 * math.sin(p)
            tail.rotation_euler.y = -0.15
        elif kind == "idle":
            body.location.z += 0.02 * math.sin(p)
            tail.rotation_euler.z = 0.35 * math.sin(p)
            head.rotation_euler.y = 0.05 * math.sin(p)
            jaw.rotation_euler.y = 0.12 + 0.06 * math.sin(p)  # soluyor
        else:
            if i == 0:
                body.location.x -= 0.12
                body.location.z -= 0.1
                head.rotation_euler.y = 0.2
                jaw.rotation_euler.y = 0.3
                for fl, hl in legs.values():
                    fl.rotation_euler.y = 0.2
                    hl.rotation_euler.y = -0.25
            elif i == 1:
                body.location.x += 0.35
                body.location.z += 0.08
                body.rotation_euler.y = -0.15
                neck.rotation_euler.y = -0.2
                jaw.rotation_euler.y = 0.75
                for fl, hl in legs.values():
                    fl.rotation_euler.y = -0.7
                    hl.rotation_euler.y = 0.5
            else:
                body.location.x += 0.12
                jaw.rotation_euler.y = 0.2
                tail.rotation_euler.y = -0.2
    return pose


# --- Hazır low-poly kurt ---

## Pozlar: (animasyon, kareler). Saldırı: çömelme, atılma, toparlanma.
WOLF_FRAMES = {
    "idle": ("Alpha idle", (1, 17, 33, 49)),
    "walk": ("RunCycle", (1, 6, 11, 16, 21, 26)),
    "attack": ("Fight", (31, 55, 67)),
}


def build_wolf_model(top, under, dark, eye):
    """Modelin malzemeleri: 002 beyaz (karın, bacak), 003 koyu gri (sırt), 004 siyah (burun), 005 kırmızı (göz)."""
    with bpy.data.libraries.load(WOLF_BLEND, link=False) as (src, dst):
        dst.objects = ["Armature", "Cube"]
        dst.actions = sorted({a for f in WOLF_FRAMES.values() for a in [f[0]]})
    arm = bpy.data.objects["Armature"]
    body = bpy.data.objects["Cube"]
    sc = bpy.context.scene
    for o in (arm, body):
        sc.collection.objects.link(o)
    root = joint("root", None, (0, 0, 0))
    fit = joint("fit", root, (0, 0, 0))
    arm.parent = fit
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions["Alpha idle"]
    sc.frame_set(1)
    bpy.context.view_layer.update()
    lo = Vector((1e9,) * 3)
    hi = Vector((-1e9,) * 3)
    deps = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(deps)
    for v in ev.to_mesh().vertices:
        w = body.matrix_world @ v.co
        lo = Vector(map(min, lo, w))
        hi = Vector(map(max, hi, w))
    ev.to_mesh_clear()
    # Model -Y yönüne bakar: +X'e çevrilir, gövde boyu 2.9 yarıçap olur, ayaklar zemine oturur
    k = 2.9 / (hi.y - lo.y)
    fit.location = (-(lo.x + hi.x) * 0.5, -(lo.y + hi.y) * 0.5, -lo.z)
    REST["fit"] = (fit, Vector(fit.location), Euler((0, 0, 0)))
    root.rotation_euler = (0, 0, math.pi / 2 - 0.45)
    root.scale = (k, k, k)
    REST["root"] = (root, Vector((0, 0, 0)), Euler(root.rotation_euler))
    bpy.context.view_layer.update()
    mats = [toon(under), toon(top), toon(dark), glow(eye)]
    for i, m in enumerate(mats):
        body.data.materials[i] = m
    for _ in mats:
        body.data.materials.append(outline_mat())
    mod = body.modifiers.new("cizgi", "SOLIDIFY")
    mod.thickness = OUTLINE / body.matrix_world.to_scale().x
    mod.offset = 1.0
    mod.use_flip_normals = True
    mod.use_rim = False
    mod.material_offset = len(mats)

    def pose(kind, i, n):
        act, frames = WOLF_FRAMES[kind]
        arm.animation_data.action = bpy.data.actions[act]
        sc.frame_set(frames[i % len(frames)])
    return pose


def wolf_builder(top, under, dark, eye, fallback):
    return lambda: build_wolf_model(top, under, dark, eye) if os.path.exists(WOLF_BLEND) else fallback()


# --- Zombi ---

def build_zombie():
    skin, shirt, pants, shoe = (0.45, 0.6, 0.4), (0.36, 0.31, 0.42), (0.26, 0.23, 0.32), (0.2, 0.16, 0.14)
    root = joint("root", None, (0, 0, 0), (0, 0, -0.8))
    hips = joint("hips", root, (0, 0, 0.92))
    ln = limb("leg_n", hips, (0, -0.16, 0), pants, shoe, 0.12, 0.84, (0.2, 0.12, 0.09), (0.07, 0, -0.02))
    lf = limb("leg_f", hips, (0, 0.16, 0), (0.22, 0.2, 0.28), shoe, 0.12, 0.84, (0.2, 0.12, 0.09), (0.07, 0, -0.02))
    torso = joint("torso", hips, (0, 0, 0))
    part("pelvis", "cube", (0.25, 0.28, 0.14), (0, 0, 0.04), col=pants, parent=torso)
    part("chest", "cube", (0.27, 0.3, 0.36), (0, 0, 0.44), col=shirt, parent=torso)
    for k, (x, y) in enumerate(((0.2, -0.22), (0.22, 0.05), (0.05, -0.3), (-0.15, -0.25))):
        part("rag%d" % k, "cone", (0.07, 0.06, 0.09), (x, y, 0.1), (math.pi, 0, 0), col=shirt, parent=torso)
    part("wound", "sphere", (0.1, 0.03, 0.08), (0.05, -0.3, 0.52), col=skin, parent=torso)
    part("ribs", "sphere", (0.06, 0.02, 0.025), (0.05, -0.32, 0.52), col=(0.85, 0.82, 0.7), parent=torso, outline=False)
    neck = joint("neck", torso, (0.02, 0, 0.8))
    part("neckp", "sphere", (0.1, 0.1, 0.12), (0, 0, 0.05), col=skin, parent=neck)
    head = joint("head", neck, (0.03, 0, 0.12), (0, 0, -0.3))
    hc, hr = (0, 0, 0.3), (0.37, 0.35, 0.38)
    part("skull", "sphere", hr, hc, col=skin, parent=head)
    part("eye_glow", "sphere", (0.07, 0.07, 0.07), on_surface(hc, hr, (0.85, -0.42, 0.12)), col=(0.95, 0.9, 0.35),
         parent=head, outline=False, is_glow=True)
    part("eye_hole", "sphere", (0.08, 0.05, 0.08), on_surface(hc, hr, (0.85, 0.4, 0.18)), col=(0.1, 0.05, 0.05),
         parent=head, outline=False)
    part("mouth", "cube", (0.04, 0.14, 0.03), on_surface(hc, hr, (0.9, 0, -0.38)), (0.2, 0, 0.1),
         col=(0.25, 0.1, 0.1), parent=head, outline=False)
    part("scar", "cube", (0.02, 0.12, 0.015), on_surface(hc, hr, (0.55, -0.2, 0.62)), (0.3, 0.6, 0),
         col=(0.25, 0.32, 0.22), parent=head, outline=False)
    for k, (x, y) in enumerate(((-0.05, 0.12), (0.08, -0.1), (-0.15, -0.08))):
        part("hair%d" % k, "sphere", (0.14, 0.13, 0.07), (x, y, 0.65), col=(0.22, 0.28, 0.18), parent=head)
    arms = {}
    for side, y in (("n", -0.36), ("f", 0.36)):
        a = joint("arm_" + side, torso, (0, y, 0.7))
        part("sleeve_" + side, "sphere", (0.13, 0.13, 0.15), (0, 0, -0.08), col=shirt, parent=a)
        part("forearm_" + side, "sphere", (0.09, 0.09, 0.33), (0, 0, -0.36), col=skin, parent=a)
        part("hand_" + side, "sphere", (0.11, 0.1, 0.12), (0, 0, -0.7), col=skin, parent=a)
        arms[side] = a

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        arm_n, arm_f = -1.35, -1.45
        torso.rotation_euler.y = 0.1
        head.rotation_euler.x = 0.18
        if kind == "walk":
            walk_legs(ln, lf, p, 0.35)
            hips.location.z += 0.03 * math.cos(2 * p)
            torso.rotation_euler.x = 0.07 * math.sin(p)
            head.rotation_euler.x = 0.18 + 0.06 * math.sin(p)
            arm_n += 0.1 * math.sin(p)
            arm_f -= 0.1 * math.sin(p)
        elif kind == "idle":
            torso.rotation_euler.x = 0.05 * math.sin(p)
            head.rotation_euler.x = 0.18 + 0.05 * math.sin(p)
            arm_n += 0.06 * math.sin(p)
            arm_f += 0.06 * math.cos(p)
        else:
            if i == 0:
                arm_n, arm_f = -2.3, -2.4
                torso.rotation_euler.y = -0.08
            elif i == 1:
                arm_n, arm_f = -0.7, -0.8
                torso.rotation_euler.y = 0.4
                hips.location.x += 0.15
                head.rotation_euler.y = 0.15
            else:
                arm_n, arm_f = -1.1, -1.2
                torso.rotation_euler.y = 0.2
        arms["n"].rotation_euler.y = arm_n
        arms["f"].rotation_euler.y = arm_f
    return pose


# --- İskelet Okçu ---

def build_skeleton():
    bone, dark = (0.92, 0.9, 0.82), (0.1, 0.07, 0.07)
    wood, string = (0.52, 0.34, 0.18), (0.92, 0.92, 0.88)
    root = joint("root", None, (0, 0, 0), (0, 0, -0.5))
    hips = joint("hips", root, (0, 0, 0.9))
    part("pelvis", "sphere", (0.14, 0.22, 0.09), (0, 0, 0.02), col=bone, parent=hips)
    legs = []
    for side, y in (("n", -0.13), ("f", 0.13)):
        j = joint("leg_" + side, hips, (0, y, 0))
        part("thigh_" + side, "sphere", (0.05, 0.05, 0.24), (0, 0, -0.22), col=bone, parent=j)
        part("knee_" + side, "sphere", (0.065, 0.065, 0.065), (0, 0, -0.44), col=bone, parent=j)
        part("shin_" + side, "sphere", (0.045, 0.045, 0.22), (0, 0, -0.65), col=bone, parent=j)
        part("foot_" + side, "sphere", (0.15, 0.07, 0.05), (0.05, 0, -0.87), col=bone, parent=j)
        legs.append(j)
    torso = joint("torso", hips, (0, 0, 0))
    part("spine", "sphere", (0.045, 0.045, 0.4), (0, 0, 0.38), col=bone, parent=torso)
    for k, (z, rr) in enumerate(((0.42, 0.17), (0.53, 0.2), (0.64, 0.21))):
        part("rib%d" % k, "torus", (rr, rr * 1.2, 0.3), (0.03, 0, z), col=bone, parent=torso)
    part("sternum", "sphere", (0.03, 0.04, 0.13), (0.22, 0, 0.54), col=bone, parent=torso)
    part("clavicle", "sphere", (0.045, 0.34, 0.045), (0, 0, 0.75), col=bone, parent=torso)
    neck = joint("neck", torso, (0, 0, 0.77))
    part("neckp", "sphere", (0.045, 0.045, 0.09), (0, 0, 0.08), col=bone, parent=neck)
    head = joint("head", neck, (0, 0, 0.16), (0, 0, -0.65))  # kafatası izleyiciye döner, yay yüzü kapatmaz
    hc, hr = (0, 0, 0.3), (0.36, 0.33, 0.35)
    part("skull", "sphere", hr, hc, col=bone, parent=head)
    jaw = joint("jaw", head, (0.05, 0, 0.08))
    part("jawp", "cube", (0.16, 0.19, 0.07), (0.08, 0, -0.03), col=bone, parent=jaw)
    part("teeth", "cube", (0.02, 0.15, 0.03), on_surface(hc, hr, (1, 0, -0.55)), col=(0.98, 0.97, 0.9),
         parent=head, outline=False)
    for s in (-1, 1):
        pos = on_surface(hc, hr, (0.85, 0.42 * s, 0.15), 1.0)
        part("socket%d" % s, "sphere", (0.08, 0.06, 0.095), pos, col=dark, parent=head, outline=False)
        part("ember%d" % s, "sphere", (0.03, 0.03, 0.03), pos + Vector((0.04, 0, 0)), col=(1.0, 0.35, 0.2),
             parent=head, outline=False, is_glow=True)
    part("nose", "sphere", (0.03, 0.03, 0.045), on_surface(hc, hr, (1, 0, -0.15)), col=dark, parent=head, outline=False)
    arms = {}
    for side, y in (("n", -0.33), ("f", 0.33)):
        a = joint("arm_" + side, torso, (0, y, 0.74))
        part("upper_" + side, "sphere", (0.04, 0.04, 0.2), (0, 0, -0.19), col=bone, parent=a)
        part("elbow_" + side, "sphere", (0.05, 0.05, 0.05), (0, 0, -0.38), col=bone, parent=a)
        part("lower_" + side, "sphere", (0.035, 0.035, 0.17), (0, 0, -0.54), col=bone, parent=a)
        part("hand_" + side, "sphere", (0.06, 0.05, 0.07), (0, 0, -0.72), col=bone, parent=a)
        arms[side] = a
    # Yay: tutulan elde, dünyaya göre dik durur (kolun açısı karşılanır)
    bow = joint("bow", arms["n"], (0, 0, -0.72))
    bow_pts = [(0.26 * (math.cos(a) - 1.0), 0, 0.6 * math.sin(a)) for a in
               (math.pi * (k / 10.0 - 0.5) for k in range(11))]
    tube("bowp", bow_pts, [0.03, 0.035, 0.04, 0.045, 0.05, 0.05, 0.05, 0.045, 0.04, 0.035, 0.03], wood, parent=bow,
         sides=8)
    top, bot = Vector(bow_pts[-1]), Vector(bow_pts[0])
    s1, s2 = stick("string1", string, bow), stick("string2", string, bow)
    arrow = stick("arrow", (0.6, 0.45, 0.3), bow, r=0.018)
    tip = part("arrowtip", "cone", (0.04, 0.04, 0.07), col=(0.6, 0.6, 0.65), parent=bow, outline=False)

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        hold = -1.3
        far = -0.25
        nock = Vector((-0.28, 0, 0))
        show_arrow = True
        if kind == "walk":
            walk_legs(legs[0], legs[1], p, 0.45)
            hips.location.z += 0.035 * math.cos(2 * p)
            far = -0.25 - 0.3 * math.sin(p)
            jaw.rotation_euler.y = 0.08 + 0.06 * math.sin(2 * p)
        elif kind == "idle":
            torso.rotation_euler.y = 0.03 * math.sin(p)
            head.rotation_euler.y = -0.04 * math.sin(p)
            jaw.rotation_euler.y = 0.1 + 0.1 * max(0.0, math.sin(2 * p))
            far = -0.25 + 0.08 * math.sin(p)
        else:
            if i == 0:
                nock = Vector((-0.72, 0, 0))
                far = -1.35
                torso.rotation_euler.y = -0.08
            elif i == 1:
                show_arrow = False
                far = -0.75
                hold = -1.6
                jaw.rotation_euler.y = 0.35
            else:
                show_arrow = False
                far = -0.45
        arms["n"].rotation_euler.y = hold
        arms["f"].rotation_euler.y = far
        bow.rotation_euler.y = -hold - torso.rotation_euler.y
        place_stick(s1, top, nock)
        place_stick(s2, nock, bot)
        place_stick(arrow, nock, nock + Vector((0.95, 0, 0)))
        tip.location = nock + Vector((0.98, 0, 0))
        tip.rotation_euler = (0, math.pi / 2, 0)
        hide(arrow, not show_arrow)
        hide(tip, not show_arrow)
    return pose


# --- Korsan ---

def build_pirate():
    skin, coat, pants, boots = (0.92, 0.74, 0.58), (0.36, 0.26, 0.47), (0.24, 0.19, 0.15), (0.16, 0.11, 0.08)
    gold, black, beard, white = (0.88, 0.76, 0.3), (0.13, 0.11, 0.11), (0.32, 0.19, 0.1), (0.94, 0.92, 0.86)
    root = joint("root", None, (0, 0, 0), (0, 0, -0.8))
    hips = joint("hips", root, (0, 0, 0.9))
    legs = []
    for side, y in (("n", -0.15), ("f", 0.15)):
        j = joint("leg_" + side, hips, (0, y, 0))
        part("pant_" + side, "sphere", (0.12, 0.12, 0.3), (0, 0, -0.25), col=pants, parent=j)
        part("boot_" + side, "sphere", (0.13, 0.13, 0.22), (0, 0, -0.65), col=boots, parent=j)
        part("toe_" + side, "sphere", (0.2, 0.12, 0.08), (0.08, 0, -0.84), col=boots, parent=j)
        legs.append(j)
    torso = joint("torso", hips, (0, 0, 0))
    part("coatp", "cube", (0.29, 0.32, 0.38), (0, 0, 0.42), col=coat, parent=torso)
    part("tail", "cube", (0.1, 0.3, 0.26), (-0.2, 0, 0.05), (0, 0.25, 0), col=coat, parent=torso)
    part("shirt", "sphere", (0.12, 0.2, 0.28), (0.21, 0, 0.5), col=white, parent=torso)
    part("belt", "sphere", (0.31, 0.34, 0.06), (0, 0, 0.14), col=black, parent=torso)
    part("buckle", "cube", (0.03, 0.08, 0.06), (0.31, 0, 0.14), col=gold, parent=torso, outline=False)
    for k in range(3):
        part("button%d" % k, "sphere", (0.025, 0.025, 0.025), (0.3, -0.16, 0.3 + k * 0.17), col=gold,
             parent=torso, outline=False)
    neck = joint("neck", torso, (0.02, 0, 0.8))
    head = joint("head", neck, (0.02, 0, 0.02))
    hc, hr = (0, 0, 0.32), (0.34, 0.33, 0.35)
    part("headp", "sphere", hr, hc, col=skin, parent=head)
    part("beard", "sphere", (0.22, 0.28, 0.2), (0.17, 0, 0.12), col=beard, parent=head)
    part("nose", "sphere", (0.08, 0.07, 0.07), on_surface(hc, hr, (1, 0, -0.05), 1.0), col=skin, parent=head)
    part("eye", "sphere", (0.045, 0.045, 0.045), on_surface(hc, hr, (0.85, 0.38, 0.22)), col=black, parent=head,
         outline=False)
    part("patch", "sphere", (0.09, 0.04, 0.08), on_surface(hc, hr, (0.82, -0.42, 0.22)), col=black, parent=head,
         outline=False)
    part("strap", "torus", (0.35, 0.34, 0.5), (0, 0, 0.42), (0.0, -0.45, 0.0), col=black, parent=head, outline=False)
    part("brim", "sphere", (0.48, 0.42, 0.05), (0, 0, 0.62), col=black, parent=head)
    part("crown", "sphere", (0.33, 0.33, 0.25), (-0.02, 0, 0.68), col=black, parent=head)
    part("fold", "cube", (0.04, 0.36, 0.14), (0.3, 0, 0.72), (0, -0.35, 0), col=black, parent=head)
    part("band", "torus", (0.32, 0.32, 0.5), (-0.02, 0, 0.67), col=gold, parent=head, outline=False)
    part("skullmark", "sphere", (0.065, 0.065, 0.065), (0.36, 0, 0.74), col=white, parent=head, outline=False)
    arms = {}
    for side, y in (("n", -0.37), ("f", 0.37)):
        a = joint("arm_" + side, torso, (0, y, 0.7))
        part("sleeve_" + side, "sphere", (0.1, 0.1, 0.33), (0, 0, -0.3), col=coat, parent=a)
        part("cuff_" + side, "sphere", (0.11, 0.11, 0.06), (0, 0, -0.6), col=white, parent=a)
        part("hand_" + side, "sphere", (0.1, 0.09, 0.1), (0, 0, -0.7), col=skin, parent=a)
        arms[side] = a
    gun = joint("gun", arms["n"], (0, 0, -0.72))
    part("barrel", "cyl", (0.035, 0.035, 0.2), (0, 0, -0.2), col=(0.27, 0.27, 0.3), parent=gun)
    part("grip", "cube", (0.05, 0.035, 0.09), (-0.07, 0, 0.03), (0, -0.4, 0), col=(0.42, 0.26, 0.12), parent=gun)
    flash = part("flash", "sphere", (0.15, 0.15, 0.2), (0, 0, -0.5), col=(1.0, 0.7, 0.2), parent=gun,
                 outline=False, is_glow=True)

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        near, far = -0.55, 0.1
        fired = False
        if kind == "walk":
            walk_legs(legs[0], legs[1], p, 0.45)
            hips.location.z += 0.035 * math.cos(2 * p)
            near = -0.55 + 0.2 * math.sin(p)
            far = 0.1 - 0.35 * math.sin(p)
        elif kind == "idle":
            torso.rotation_euler.y = 0.03 * math.sin(p)
            near = -0.55 + 0.05 * math.sin(p)
            far = 0.1 + 0.05 * math.cos(p)
        else:
            if i == 0:
                near = -1.5
                torso.rotation_euler.y = -0.05
            elif i == 1:
                near = -1.75
                fired = True
                torso.rotation_euler.y = -0.12
            else:
                near = -1.2
        arms["n"].rotation_euler.y = near
        arms["f"].rotation_euler.y = far
        hide(flash, not fired)
    return pose


# --- Hayalet ---

def ghost_bm(phase):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=18, radius=1.0)
    for v in bm.verts:
        x, y, z = v.co
        if z < 0.0:
            t = -z
            az = math.atan2(y, x)
            rho = math.sqrt(max(0.0, 1.0 - t * t))
            flare = 1.0 + 0.2 * t
            if t < 0.92:
                rad = flare
            else:
                rad = flare * (1.0 - t) / 0.08
            dirv = Vector((math.cos(az), math.sin(az), 0.0)) if rho > 1e-4 else Vector((0, 0, 0))
            wave = 0.12 * math.sin(5 * az + phase) * min(1.0, t * 1.2)
            v.co = dirv * rad * 0.95 + Vector((0, 0, -t * 1.15 + wave))
    bmesh.ops.scale(bm, vec=(0.82, 0.76, 0.95), verts=bm.verts)
    return bm


def build_ghost():
    sheet = (0.84, 0.9, 1.0)
    root = joint("root", None, (0, 0, 0), (0, 0, -0.75))
    body = joint("body", root, (0, 0, 1.35))
    ob = _finish("sheet", ghost_bm(0.0), sheet, body, (0, 0, 0), True, False)
    face = joint("face", body, (0, 0, 0))
    radii = (0.82, 0.76, 0.95)
    eyes = []
    for s in (-1, 1):
        eyes.append(part("eye%d" % s, "sphere", (0.07, 0.11, 0.16), on_surface((0, 0, 0), radii, (0.9, 0.33 * s, 0.18)),
                         col=(0.06, 0.06, 0.14), parent=face, outline=False))
    mouth = part("mouth", "sphere", (0.07, 0.1, 0.1), on_surface((0, 0, 0), radii, (0.95, 0, -0.2)),
                 col=(0.06, 0.06, 0.14), parent=face, outline=False)
    arms = []
    for s in (-1, 1):
        a = joint("arm%d" % s, body, (0.15, 0.68 * s, -0.25))
        part("armp%d" % s, "sphere", (0.26, 0.13, 0.12), (0.12, 0.05 * s, 0), (0, 0.3, 0), col=sheet, parent=a)
        arms.append(a)

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        phase = p
        mouth.scale = (1, 1, 1)
        if kind in ("idle", "walk"):
            body.location.z += 0.12 * math.sin(p)
            for k, a in enumerate(arms):
                a.rotation_euler.y = -0.2 + 0.25 * math.sin(p + k * math.pi)
            if kind == "walk":
                body.rotation_euler.y = 0.18
                phase = p * 2
        else:
            body.rotation_euler.y = (-0.1, 0.35, 0.15)[i]
            body.location.x += (-0.1, 0.4, 0.15)[i]
            s = (1.3, 2.2, 1.5)[i]
            mouth.scale = (1, s, s)
            for a in arms:
                a.rotation_euler.y = (-0.9, -1.2, -0.5)[i]
        bm = ghost_bm(phase)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(ob.data)
        bm.free()
    return pose


# --- Dev Yengeç ---

def build_crab():
    shell, light, dark = (0.92, 0.38, 0.22), (1.0, 0.56, 0.36), (0.68, 0.24, 0.15)
    root = joint("root", None, (0, 0, 0), (0, 0, -1.4))  # yengeç önden görünür, bacaklar iki yana açılır
    body = joint("body", root, (0, 0, 0.55))
    part("shell", "sphere", (0.7, 0.62, 0.34), (0, 0, 0), col=shell, parent=body)
    for k, (x, y) in enumerate(((0.15, -0.2), (-0.15, 0.15), (0.0, 0.0), (-0.3, -0.2))):
        part("bump%d" % k, "sphere", (0.14, 0.12, 0.06), (x, y, 0.3), col=light, parent=body)
    part("mouthp", "cube", (0.04, 0.16, 0.03), (0.66, 0, -0.08), col=(0.3, 0.08, 0.06), parent=body, outline=False)
    stalks = []
    for s in (-1, 1):
        j = joint("stalk%d" % s, body, (0.42, 0.16 * s, 0.22))
        part("stalkp%d" % s, "sphere", (0.035, 0.035, 0.14), (0, 0, 0.13), col=dark, parent=j)
        part("eyeball%d" % s, "sphere", (0.09, 0.09, 0.09), (0, 0, 0.3), col=(0.97, 0.97, 0.97), parent=j)
        part("pupil%d" % s, "sphere", (0.04, 0.04, 0.045), (0.07, -0.03, 0.31), col=(0.05, 0.05, 0.05), parent=j,
             outline=False)
        stalks.append(j)
    legs = []
    for s in (-1, 1):
        for k, x in enumerate((0.22, -0.08, -0.38)):
            hip = Vector((x, 0.5 * s, -0.02))
            ob = tube("leg%d_%d" % (s, k), [(0, 0, 0), (0, 0.1, 0), (0, 0.2, 0), (0, 0.3, 0)], [0.07, 0.06, 0.05, 0.03], dark,
                      parent=body)
            legs.append((ob, hip, s, k))
    claws = []
    for s in (-1, 1):
        arm = tube("arm%d" % s, [(0, 0, 0), (0, 0, 0.1), (0, 0, 0.2)], [0.09, 0.08, 0.08], shell, parent=body)
        pivot = joint("claw%d" % s, body, (0.85, 0.62 * s, 0.45))
        part("palm%d" % s, "sphere", (0.3, 0.2, 0.24), (0.05, 0, 0), col=light, parent=pivot)
        part("lower%d" % s, "cone", (0.09, 0.07, 0.24), (0.38, 0, -0.07), (0, math.pi / 2 + 0.25, 0), col=light,
             parent=pivot)
        finger = joint("finger%d" % s, pivot, (0.2, 0, 0.08))
        part("upper%d" % s, "cone", (0.08, 0.06, 0.22), (0.17, 0, 0), (0, math.pi / 2, 0), col=dark, parent=finger)
        claws.append((arm, pivot, finger, s))

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        reach, snap = 0.0, 0.25
        if kind == "walk":
            body.location.z += 0.03 * math.cos(2 * p)
            body.rotation_euler.x = 0.06 * math.sin(p)
            snap = 0.3 + 0.1 * math.sin(p)
        elif kind == "idle":
            body.location.z += 0.015 * math.sin(p)
            snap = 0.15 + 0.25 * max(0.0, math.sin(p))
            for st in stalks:
                st.rotation_euler.x = 0.1 * math.sin(p)
        else:
            reach = (-0.1, 0.35, 0.12)[i]
            snap = (0.6, 0.0, 0.2)[i]
        for ob, hip, s, k in legs:
            ph = p + k * math.pi + (math.pi if s > 0 else 0)
            step = math.sin(ph) * 0.13 if kind == "walk" else 0.0
            lift = max(0.0, math.cos(ph)) * 0.12 if kind == "walk" else 0.0
            knee = hip + Vector((step * 0.5 + (k - 1) * 0.05, 0.5 * s, 0.38 + lift))
            foot = hip + Vector((step + (k - 1) * 0.16, 0.95 * s, -0.55 + lift))
            retube(ob, [hip, (hip + knee) * 0.5 + Vector((0, 0, 0.08)), knee, foot], [0.06, 0.055, 0.045, 0.012])
        for arm, pivot, finger, s in claws:
            pivot.location.x += reach
            pivot.location.z += reach * 1.1
            pivot.rotation_euler.y = -reach * 0.8  # saldırıda kıskaç havaya kalkar
            finger.rotation_euler.y = -snap
            shoulder = Vector((0.5, 0.42 * s, 0.05))
            elbow = Vector((0.65 + reach * 0.5, 0.72 * s, 0.3))
            retube(arm, [shoulder, elbow, pivot.location - Vector((0.12, 0, 0))], [0.09, 0.085, 0.08])
    return pose


# --- Ejderha ---

def wing_bm():
    pts = [(0.35, 0, 0.0), (0.3, 0, 0.85), (0.15, 0, 1.7), (-0.25, 0, 1.4), (-0.6, 0, 1.85), (-0.85, 0, 1.15),
           (-1.3, 0, 1.3), (-1.15, 0, 0.5), (-0.55, 0, 0.0)]
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.04)
    return bm


def build_dragon():
    red, dark, belly, horn = (0.74, 0.17, 0.14), (0.45, 0.09, 0.08), (0.96, 0.76, 0.42), (0.93, 0.88, 0.74)
    root = joint("root", None, (0, 0, 0), (0, 0, -0.35))
    body = joint("body", root, (0, 0, 1.55))
    part("torso", "sphere", (0.88, 0.5, 0.52), (0, 0, 0), col=red, parent=body)
    part("bellyp", "sphere", (0.72, 0.42, 0.38), (0.08, 0, -0.18), col=belly, parent=body)
    for k in range(4):
        part("spike%d" % k, "cone", (0.08, 0.05, 0.14), (0.45 - k * 0.32, 0, 0.5 - abs(k - 1.2) * 0.04),
             (0, -0.4, 0), col=dark, parent=body)
    neck = tube("neckp", [(0, 0, 0)] * 4, [0.3, 0.27, 0.23, 0.2], red, parent=body)
    head = joint("head", body, (1.15, 0, 0.82))
    part("skull", "sphere", (0.36, 0.3, 0.27), (0, 0, 0), col=red, parent=head)
    part("snout", "sphere", (0.34, 0.2, 0.15), (0.33, 0, -0.03), col=red, parent=head)
    part("mouth_in", "sphere", (0.28, 0.13, 0.07), (0.33, 0, -0.12), col=(0.4, 0.05, 0.05), parent=head, outline=False)
    jaw = joint("jaw", head, (0.05, 0, -0.1))
    part("jawp", "sphere", (0.36, 0.17, 0.07), (0.28, 0, -0.05), col=belly, parent=jaw)
    for k in range(3):
        for s in (-1, 1):
            part("tooth%d%d" % (k, s), "cone", (0.025, 0.025, 0.05), (0.42 + k * 0.1, 0.12 * s, -0.12),
                 (math.pi, 0, 0), col=horn, parent=head, outline=False)
    for s in (-1, 1):
        part("horn%d" % s, "cone", (0.08, 0.08, 0.3), (-0.15, 0.15 * s, 0.32), (0.25 * s, -1.0, 0), col=horn, parent=head)
        part("eye%d" % s, "sphere", (0.075, 0.07, 0.06), (0.2, 0.2 * s, 0.1), col=(1.0, 0.85, 0.2), parent=head,
             outline=False, is_glow=True)
        part("slit%d" % s, "sphere", (0.015, 0.02, 0.05), (0.26, 0.22 * s, 0.1), col=(0.1, 0.0, 0.0), parent=head,
             outline=False)
        part("brow%d" % s, "sphere", (0.14, 0.08, 0.05), (0.15, 0.2 * s, 0.2), (0, 0.3, 0), col=dark, parent=head)
    mouth = joint("mouth", head, (0.68, 0, -0.1))
    wings = []
    for s in (-1, 1):
        w = joint("wing%d" % s, body, (0.15, 0.35 * s, 0.35))
        _finish("membrane%d" % s, wing_bm(), dark, w, (0, 0, 0), True, False)
        for k, tipv in enumerate(((0.15, 0, 1.7), (-0.6, 0, 1.85), (-1.3, 0, 1.3))):
            tube("bone%d_%d" % (s, k), [(0.3, 0, 0.1), Vector(tipv) * 0.5 + Vector((0.12, 0, 0.1)), tipv],
                 [0.06, 0.045, 0.025], red, parent=w, sides=8)
        wings.append((w, s))
    tail = tube("tailp", [(0, 0, 0)] * 8, [0.3, 0.25, 0.2, 0.16, 0.12, 0.09, 0.07, 0.05], red, parent=body)
    spade = part("spade", "cone", (0.18, 0.05, 0.16), (0, 0, 0), col=dark, parent=body)
    limbs = []
    for k, (x, z) in enumerate(((0.42, -0.32), (-0.45, -0.3))):
        for s in (-1, 1):
            j = joint("limb%d%d" % (k, s), body, (x, 0.28 * s, z))
            c = red if s < 0 else dark
            tube("limbp%d%d" % (k, s), [(0, 0, 0.05), (0.08, 0, -0.2), (0.02, 0, -0.38)], [0.12, 0.08, 0.06], c,
                 parent=j, sides=10)
            part("claw%d%d" % (k, s), "sphere", (0.09, 0.07, 0.05), (0.07, 0, -0.4), col=horn, parent=j)
            limbs.append(j)

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        flap_p = p * (2 if kind == "walk" else 1)
        if kind == "attack":
            flap_p = TAU * (0.2 + 0.25 * i)
        flap = 0.15 + 0.6 * (1 - math.cos(flap_p))
        for w, s in wings:
            w.rotation_euler.x = -s * flap
        body.location.z += -0.1 * math.cos(flap_p)
        head_off = Vector((0, 0, 0))
        jaw_open = 0.08
        if kind == "attack":
            head_off = Vector(((-0.2, 0.3, 0.1)[i], 0, (0.1, -0.15, 0.0)[i]))
            jaw_open = (0.25, 0.75, 0.3)[i]
        head.location += head_off + Vector((0, 0, 0.04 * math.sin(p)))
        head.rotation_euler.y = 0.1 if kind == "attack" and i == 1 else 0.0
        jaw.rotation_euler.y = jaw_open
        h = head.location
        retube(neck, [(0.55, 0, 0.18), (0.82, 0, 0.35), (h.x - 0.12, 0, h.z - 0.22), (h.x - 0.05, 0, h.z - 0.05)],
               [0.3, 0.26, 0.22, 0.2])
        tpts = []
        for k in range(8):
            t = k / 7.0
            tpts.append((-0.7 - t * 1.6, 0.15 * math.sin(p * 1 + t * 2.5) * t,
                         -0.05 - 0.35 * t + 0.25 * math.sin(p + t * 3.0) * t))
        retube(tail, tpts, [0.3, 0.25, 0.2, 0.16, 0.12, 0.09, 0.07, 0.05])
        end, prev = Vector(tpts[-1]), Vector(tpts[-2])
        spade.location = end + (end - prev).normalized() * 0.1
        spade.rotation_mode = "QUATERNION"
        spade.rotation_quaternion = (end - prev).to_track_quat("Z", "Y")
        for k, j in enumerate(limbs):
            j.rotation_euler.y = 0.3 + 0.1 * math.sin(p + k)
    return pose, mouth


# --- Kraken ---

def build_kraken():
    skin, spot, light = (0.48, 0.22, 0.54), (0.64, 0.38, 0.7), (0.72, 0.52, 0.78)
    root = joint("root", None, (0, 0, 0), (0, 0, -1.1))
    m = bpy.data.meshes.new("su")
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=6.0)
    bm.to_mesh(m)
    bm.free()
    water = bpy.data.objects.new("su", m)
    bpy.context.scene.collection.objects.link(water)
    water.location = (0, 0, 0.0)
    m.materials.append(holdout())
    body = joint("body", root, (0, 0, 0))
    mantle = joint("mantle", body, (0, 0, 0.95), (0, -0.25, 0))
    mc, mr = (0, 0, 0), (0.74, 0.72, 0.98)
    part("mantlep", "sphere", mr, mc, col=skin, parent=mantle)
    for k, d in enumerate(((-0.3, -0.6, 0.6), (-0.6, 0.2, 0.7), (-0.1, -0.85, 0.1), (-0.55, -0.4, -0.1), (0.1, -0.5, 0.75))):
        part("spot%d" % k, "sphere", (0.1, 0.1, 0.1), on_surface(mc, mr, d, 0.97), col=spot, parent=mantle, outline=False)
    for s in (-1, 1):
        pos = on_surface(mc, mr, (0.8, 0.42 * s, -0.42), 0.95) + Vector((0, 0, 0))
        part("eye%d" % s, "sphere", (0.17, 0.17, 0.17), pos, col=(1.0, 0.86, 0.22), parent=mantle, outline=True,
             is_glow=True)
        part("pupil%d" % s, "cube", (0.04, 0.03, 0.11), pos + Vector((0.15, 0, 0)), col=(0.05, 0.02, 0.02),
             parent=mantle, outline=False)
    part("foam", "torus", (0.95, 0.95, 0.6), (0, 0, 0.02), col=(0.92, 0.96, 1.0), parent=body)
    tentacles = []
    for k in range(6):
        az = TAU * (k + 0.5) / 6.0
        ob = tube("tent%d" % k, [(0, 0, 0)] * 12, [0.1] * 12, skin, parent=body, sides=10)
        tentacles.append((ob, az, k))
    radii = [0.2 * (1.0 - 0.8 * t) + 0.02 for t in (i / 11.0 for i in range(12))]

    def pose(kind, i, n):
        reset_pose()
        p = TAU * i / n
        speed = 2 if kind == "walk" else 1
        body.location.z += 0.06 * math.sin(p * speed)
        mantle.rotation_euler.y = -0.25 + 0.05 * math.sin(p * speed)
        for ob, az, k in tentacles:
            out = Vector((math.cos(az), math.sin(az), 0))
            side = Vector((-math.sin(az), math.cos(az), 0))
            lift, reach = 1.0, 1.0
            front = math.cos(az) > 0.3  # +X yönündeki (öndeki) dokunaçlar saldırır
            if kind == "attack" and front:
                lift = (1.8, 0.55, 1.2)[i]
                reach = (0.8, 1.6, 1.15)[i]
            pts = []
            for j in range(12):
                t = j / 11.0
                wave = math.sin(p * speed + k * 1.3 + t * 4.0) * 0.28 * t
                curl = max(0.0, t - 0.7) / 0.3
                pos = out * (0.55 + 1.15 * t * reach - 0.35 * curl * curl) + side * wave
                pos.z = 0.05 + (1.35 * t - 0.95 * t * t) * lift + 0.25 * curl * curl * lift
                if kind == "attack" and front and i == 1:
                    pos.z = 0.05 + (0.9 * t - 0.85 * t * t)
                pts.append(pos)
            retube(ob, pts, radii, sides=10)
    return pose


# --- Çalıştırma ---

MONSTERS = {
    # tür: (kurucu, kare çözünürlüğü, oyundaki yarıçap (dış çizgi kalınlığı için), dış çizgi rengi[, ORTHO])
    "wolf": (wolf_builder((0.5, 0.51, 0.57), (0.84, 0.83, 0.8), (0.12, 0.1, 0.1), (1.0, 0.78, 0.15),
                          lambda: build_wolf((0.6, 0.6, 0.66), (0.42, 0.42, 0.48), (0.82, 0.8, 0.78), (1.0, 0.78, 0.15))),
             192, 16, (0.1, 0.08, 0.1)),
    "snow_wolf": (wolf_builder((0.78, 0.85, 0.95), (0.98, 0.99, 1.0), (0.2, 0.24, 0.32), (0.35, 0.8, 1.0),
                               lambda: build_wolf((0.9, 0.93, 0.98), (0.7, 0.78, 0.88), (1.0, 1.0, 1.0), (0.35, 0.8, 1.0))),
                  192, 16, (0.14, 0.18, 0.28)),
    "zombie": (build_zombie, 192, 17, (0.1, 0.08, 0.09)),
    "skeleton": (build_skeleton, 192, 15, (0.12, 0.1, 0.1)),
    "ghost": (build_ghost, 192, 15, (0.25, 0.3, 0.48)),
    "crab": (build_crab, 192, 17, (0.2, 0.06, 0.04)),
    "pirate": (build_pirate, 192, 15, (0.08, 0.06, 0.07)),
    "dragon": (build_dragon, 448, 46, (0.16, 0.04, 0.03), 6.5),
    "kraken": (build_kraken, 448, 44, (0.14, 0.05, 0.16), 6.0),
}


def render_type(name):
    global OUTLINE, OUTLINE_COL, ORTHO
    build, res, r_world, line = MONSTERS[name][:4]
    ORTHO = MONSTERS[name][4] if len(MONSTERS[name]) > 4 else 4.5
    OUTLINE = 1.7 / r_world
    OUTLINE_COL = line
    sc, cam = setup_scene(res)
    built = build()
    marker = None
    if isinstance(built, tuple):
        built, marker = built
    out_dir = os.path.join(OUT, name)
    os.makedirs(out_dir, exist_ok=True)
    for kind, n in POSES.items():
        for i in range(n):
            built(kind, i, n)
            bpy.context.view_layer.update()
            sc.render.filepath = os.path.join(out_dir, "%s%d.png" % (kind, i))
            bpy.ops.render.render(write_still=True)
            if marker is not None and kind == "attack" and i == 1:
                co = world_to_camera_view(sc, cam, marker.matrix_world.translation)
                print("AGIZ %s: x=%.3f y=%.3f (yarıçap birimi, ayaklara göre)"
                      % (name, (co.x - FOOT[0]) * ORTHO, ((1.0 - co.y) - FOOT[1]) * ORTHO))
    print("BITTI", name)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for name in (argv or list(MONSTERS)):
        render_type(name)


main()
