"""Gera os fundos e a identidade visual do Terço Virtual, do zero, no Blender.

Uso (render headless):

    blender -b -P tools/blender/render.py -- --variant phone --out tools/blender/out

Variantes:
    phone_destaque / tablet_destaque   terço de cristal nítido em primeiro plano (A)
    phone_discreto / tablet_discreto   contas desfocadas nas bordas (B)
    icon                               1024x1024 com fundo
    logo                               1024x1024 transparente (splash)
Celular em retrato 1080x2400 (9:20); tablet em retrato 1600x2560 (5:8).

Opções:
    --samples N      amostras do Cycles (padrão 128)
    --save-blend P   grava a cena montada em P (ex.: tools/blender/terco_fundo.blend)

Tudo é gerado proceduralmente e com semente fixa: rodar de novo produz a mesma imagem.
"""

import math
import os
import random
import sys

import bpy

# Paleta (espelha PearlPalette em lib/presentation/theme/app_theme.dart).
IVORY = (0xFB, 0xF8, 0xF1)
PEARL_GRAY = (0xE6, 0xE3, 0xDC)
SOFT_GOLD = (0xB8, 0x96, 0x3E)

SIZES = {
    "phone_destaque": (1080, 2400),
    "tablet_destaque": (1600, 2560),
    "phone_discreto": (1080, 2400),
    "tablet_discreto": (1600, 2560),
    "icon": (1024, 1024),
    "logo": (1024, 1024),
}


def srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lin(rgb):
    return tuple(srgb_to_linear(c) for c in rgb) + (1.0,)


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    opts = {"variant": "phone_destaque", "out": "tools/blender/out", "samples": 128, "save_blend": None}
    i = 0
    while i < len(argv):
        key = argv[i]
        if key == "--variant":
            opts["variant"] = argv[i + 1]
        elif key == "--out":
            opts["out"] = argv[i + 1]
        elif key == "--samples":
            opts["samples"] = int(argv[i + 1])
        elif key == "--save-blend":
            opts["save_blend"] = argv[i + 1]
        else:
            raise SystemExit(f"Argumento desconhecido: {key}")
        i += 2
    if opts["variant"] not in SIZES:
        raise SystemExit(f"Variante inválida: {opts['variant']}")
    return opts


# --------------------------------------------------------------------------- materiais


def new_material(name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    return mat, nt


def principled(name, **inputs):
    mat, nt = new_material(name)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    for key, value in inputs.items():
        bsdf.inputs[key].default_value = value
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def crystal_material():
    return principled(
        "Cristal",
        **{
            "Base Color": (1, 1, 1, 1),
            "Roughness": 0.03,
            "IOR": 1.5,
            "Transmission Weight": 1.0,
        },
    )


def gold_material():
    return principled(
        "Ouro",
        **{"Base Color": lin((0xB8, 0x8C, 0x40)), "Metallic": 1.0, "Roughness": 0.34},
    )


def emission_material(name, color, strength):
    mat, nt = new_material(name)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def backdrop_material(edge=PEARL_GRAY):
    """Fundo pérola: brilho radial marfim no centro, cinza-perolado nas bordas."""
    mat, nt = new_material("FundoPerola")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    grad = nt.nodes.new("ShaderNodeTexGradient")
    grad.gradient_type = "QUADRATIC_SPHERE"
    mapping = nt.nodes.new("ShaderNodeMapping")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping.inputs["Location"].default_value = (-0.85, -0.85, 0)  # centro do gradiente em (0.5, 0.5) com escala 1.7
    mapping.inputs["Scale"].default_value = (1.7, 1.7, 1.0)
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = lin(edge)
    ramp.color_ramp.elements[1].position = 0.6
    ramp.color_ramp.elements[1].color = lin(IVORY)
    nt.links.new(coord.outputs["Generated"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], grad.inputs["Vector"])
    nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def gradient_softbox(name, location, size):
    """Caixa de luz com gradiente quente: dá brilho metálico ao ouro de frente."""
    bpy.ops.mesh.primitive_plane_add(size=size, location=location, rotation=(math.radians(-90), 0, math.radians(35)))
    obj = bpy.context.active_object
    obj.name = name
    obj.visible_camera = False
    mat, nt = new_material(name)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    grad = nt.nodes.new("ShaderNodeTexGradient")
    coord = nt.nodes.new("ShaderNodeTexCoord")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.0, (0.25, 0.15, 0.06, 1)
    stops[1].position, stops[1].color = 1.0, (0.95, 0.88, 0.7, 1)
    mid = stops.new(0.55)
    mid.color = (0.95, 0.72, 0.32, 1)
    nt.links.new(coord.outputs["Generated"], grad.inputs["Vector"])
    nt.links.new(grad.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.1
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    obj.data.materials.append(mat)
    return obj


# --------------------------------------------------------------------------- geometria


def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def make_crystal_proto(material):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0)
    obj = bpy.context.active_object
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = False  # faces planas: contas lapidadas, como na referência
    bpy.context.scene.collection.objects.unlink(obj)
    return obj


def make_gold_proto(material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1.0)
    obj = bpy.context.active_object
    obj.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    bpy.context.scene.collection.objects.unlink(obj)
    return obj


def instance(proto, location, radius, rng, squash=0.85):
    obj = proto.copy()  # compartilha a malha
    obj.location = location
    obj.scale = (radius, radius * squash, radius)
    obj.rotation_euler = (rng.uniform(0, math.pi), rng.uniform(0, math.pi), rng.uniform(0, math.pi))
    return link(obj)


def walk_polyline(points, spacing):
    """Pontos igualmente espaçados ao longo de uma polilinha 2D."""
    out = []
    carry = 0.0
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        seg = math.hypot(x1 - x0, z1 - z0)
        pos = carry
        while pos <= seg:
            t = pos / seg
            out.append((x0 + (x1 - x0) * t, z0 + (z1 - z0) * t))
            pos += spacing
        carry = pos - seg
    return out


def catmull_rom(points, samples=24):
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for s in range(samples):
            t = s / samples
            t2, t3 = t * t, t * t * t
            out.append(
                tuple(
                    0.5
                    * (
                        2 * p1[k]
                        + (-p0[k] + p2[k]) * t
                        + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                        + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3
                    )
                    for k in range(2)
                )
            )
    out.append(points[-1])
    return out


def add_chain(crystal, gold, rng, depth, screen_pts, radius_frac, cam_y, half_w, half_h):
    """Cria um fio de contas ao longo de uma curva dada em coordenadas de tela (-1..1)."""
    hw, hh = half_w(depth), half_h(depth)
    r = radius_frac * hw
    curve = catmull_rom([(u * hw, v * hh) for u, v in screen_pts])
    spacing = r * 2.05
    count = 0
    for i, (x, z) in enumerate(walk_polyline(curve, spacing)):
        loc = (x, cam_y + depth, z)
        if i % 4 == 3:
            instance(gold, loc, r * 0.55, rng, squash=1.0)
        else:
            instance(crystal, loc, r, rng)
        count += 1
    return count


# --------------------------------------------------------------------------- cenas


def setup_world(scene):
    world = bpy.data.worlds.new("Mundo")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = lin((0xF4, 0xEF, 0xE4))
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world


def add_softbox(name, location, size, rotation, strength, color=(1.0, 0.97, 0.9, 1.0)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(emission_material(name, color, strength))
    obj.visible_camera = False  # ilumina e reflete, mas não aparece no quadro
    return obj


def setup_camera(scene, width, height, ortho_scale=None):
    cam_data = bpy.data.cameras.new("Camera")
    cam = bpy.data.objects.new("Camera", cam_data)
    link(cam)
    scene.camera = cam
    cam_y = -12.0
    cam.location = (0, cam_y, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)
    if ortho_scale:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho_scale
    else:
        cam_data.lens = 50
        cam_data.sensor_fit = "HORIZONTAL"
        cam_data.sensor_width = 36
        cam_data.dof.use_dof = True
        cam_data.dof.focus_distance = 12.0
        cam_data.dof.aperture_fstop = 0.12  # cena em metros: abertura enorme para bokeh visível
    return cam, cam_y


def build_background_scene(scene, variant, rng):
    width, height = SIZES[variant]
    aspect = height / width
    cam, cam_y = setup_camera(scene, width, height)

    def half_w(depth):
        return depth * 36 / 50 / 2

    def half_h(depth):
        return half_w(depth) * aspect

    # Pano de fundo pérola, atrás de tudo.
    bd_depth = 40.0
    plane_w = half_w(bd_depth) * 2.4
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, cam_y + bd_depth, 0), rotation=(math.radians(90), 0, 0))
    backdrop = bpy.context.active_object
    backdrop.scale = (plane_w, plane_w * aspect, 1)
    backdrop.data.materials.append(backdrop_material())

    # Caixas de luz suaves (fora do quadro) para refletir no ouro e no cristal.
    add_softbox("LuzTopoEsq", (-9, cam_y + 6, 14), 12, (math.radians(60), 0, math.radians(-35)), 22)
    add_softbox("LuzDir", (11, cam_y + 4, -2), 10, (math.radians(90), 0, math.radians(70)), 14)

    crystal = make_crystal_proto(crystal_material())
    gold = make_gold_proto(gold_material())

    # Fios de contas desfocados nas bordas; o centro fica livre para o texto/terço.
    chain = lambda depth, pts, rf: add_chain(crystal, gold, rng, depth, pts, rf, cam_y, half_w, half_h)
    chain(6.0, [(-1.25, -1.1), (-0.9, -0.6), (-1.0, -0.15), (-0.82, 0.3), (-1.0, 0.62), (-1.3, 0.8)], 0.085)
    chain(8.5, [(1.3, 1.15), (0.92, 0.82), (1.0, 0.4), (0.78, 0.02), (1.0, -0.25), (1.3, -0.4)], 0.07)
    chain(15.0, [(1.2, -1.15), (0.85, -0.95), (0.62, -1.02), (0.4, -1.2)], 0.05)

    # Pontos de luz distantes (bokeh), longe do centro.
    for _ in range(26):
        side = rng.choice((-1, 1))
        u = side * rng.uniform(0.62, 1.1)
        v = rng.uniform(-1.05, 1.05)
        depth = rng.uniform(20, 30)
        r = rng.uniform(0.014, 0.03) * half_w(depth)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, radius=1.0)
        dot = bpy.context.active_object
        dot.location = (u * half_w(depth), cam_y + depth, v * half_h(depth))
        dot.scale = (r, r, r)
        warm = rng.uniform(0.0, 1.0)
        color = (1.0, 0.93 - 0.12 * warm, 0.78 - 0.25 * warm, 1.0)
        dot.data.materials.append(emission_material("Bokeh", color, rng.uniform(1.1, 1.8)))


def build_emblem(scene, variant, rng):
    """Terço em volta de uma cruz: ícone e logo do splash."""
    ortho = 2.0
    cam, cam_y = setup_camera(scene, 1024, 1024, ortho_scale=ortho)

    if variant == "icon":
        bpy.ops.mesh.primitive_plane_add(size=1, location=(0, cam_y + 30, 0), rotation=(math.radians(90), 0, 0))
        backdrop = bpy.context.active_object
        backdrop.scale = (ortho * 1.1, ortho * 1.1, 1)
        backdrop.data.materials.append(backdrop_material(edge=(0xDF, 0xD9, 0xC8)))

    add_softbox("LuzTopoEsq", (-6, cam_y + 3, 7), 9, (math.radians(55), 0, math.radians(-35)), 45)
    add_softbox("LuzDir", (7, cam_y + 3, -1), 8, (math.radians(90), 0, math.radians(70)), 30)
    gradient_softbox("LuzFrontal", (0, cam_y - 3, 0.5), 7)

    crystal = make_crystal_proto(crystal_material())
    gold = make_gold_proto(gold_material())

    # Laço de contas, diâmetro ~64% do quadro: cabe na zona segura do ícone adaptativo.
    ring_r = 0.64 * ortho / 2
    count = 36
    for i in range(count):
        ang = 2 * math.pi * i / count
        loc = (ring_r * math.cos(ang), 0.0, ring_r * math.sin(ang))
        if i % 4 == 3:
            instance(gold, loc, 0.028, rng, squash=1.0)
        else:
            instance(crystal, loc, 0.052, rng)

    # Fio dourado ligando as contas (reforça a leitura do laço em tamanhos pequenos).
    bpy.ops.mesh.primitive_torus_add(
        major_radius=ring_r, minor_radius=0.006, location=(0, 0.05, 0), rotation=(math.radians(90), 0, 0)
    )
    bpy.context.active_object.data.materials.append(gold_material())

    # Cruz dourada no centro; espessuras diferentes evitam faces coplanares.
    def bar(size, loc):
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
        obj = bpy.context.active_object
        obj.scale = size
        obj.data.materials.append(gold_material())
        mod = obj.modifiers.new("Chanfro", "BEVEL")
        mod.width = 0.028
        mod.segments = 8
        return obj

    bar((0.13, 0.07, 0.66), (0, 0, -0.04))
    bar((0.44, 0.085, 0.13), (0, 0, 0.12))

    # Medalhão no topo do laço.
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, location=(0, 0, ring_r))
    medal = bpy.context.active_object
    medal.scale = (0.075, 0.03, 0.075)
    bpy.ops.object.shade_smooth()
    medal.data.materials.append(gold_material())


def add_chain_curve(points_xz, y, radius, material):
    """Correntinha dourada passando pelo centro das contas."""
    curve = bpy.data.curves.new("Corrente", "CURVE")
    curve.dimensions = "3D"
    spline = curve.splines.new("POLY")
    spline.points.add(len(points_xz) - 1)
    for point, (x, z) in zip(spline.points, points_xz):
        point.co = (x, y, z, 1.0)
    curve.bevel_depth = radius
    curve.bevel_resolution = 3
    obj = bpy.data.objects.new("Corrente", curve)
    obj.data.materials.append(material)
    return link(obj)


def build_hero_scene(scene, variant, rng):
    """Terço de cristal nítido e em primeiro plano, emoldurando uma faixa central calma.

    Faixa do topo: fio de contas em onda. Faixa de baixo: medalha, crucifixo e dois
    fios que saem pelas laterais. O meio da tela fica livre para o texto da oração.
    """
    width, height = SIZES[variant]
    aspect = height / width
    cam, cam_y = setup_camera(scene, width, height)
    cam.data.dof.use_dof = False  # tudo nítido

    depth = 12.0
    ww = 2 * (depth * 36 / 50 / 2)  # largura visível no plano do terço
    y0 = cam_y + depth

    def pos(fx, yw):
        """fx: fração da largura (0..1); yw: distância do topo, em larguras."""
        return (fx - 0.5) * ww, (aspect / 2 - yw) * ww

    def from_bottom(fx, d):
        return pos(fx, aspect - d)

    # Fundo liso marfim/cinza-perolado e luzes suaves.
    bd_depth = 40.0
    plane_w = (bd_depth * 36 / 50 / 2) * 2.4
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, cam_y + bd_depth, 0), rotation=(math.radians(90), 0, 0))
    backdrop = bpy.context.active_object
    backdrop.scale = (plane_w, plane_w * aspect, 1)
    backdrop.data.materials.append(backdrop_material())
    add_softbox("LuzTopoEsq", (-9, cam_y + 6, 14), 12, (math.radians(60), 0, math.radians(-35)), 22)
    add_softbox("LuzDir", (11, cam_y + 4, -2), 10, (math.radians(90), 0, math.radians(70)), 14)
    gradient_softbox("LuzFrontal", (0, cam_y - 3, 0.5), 9)

    crystal = make_crystal_proto(crystal_material())
    gold = make_gold_proto(gold_material())
    gold_mat = gold_material()
    r = 0.05 * ww

    def strand(points):
        pts = catmull_rom(points)
        placed = walk_polyline(pts, r * 2.1)
        for i, (x, z) in enumerate(placed):
            loc = (x, y0 + rng.uniform(-0.12, 0.12), z)
            if i % 3 == 2:
                instance(gold, loc, r * 0.58, rng, squash=1.0)
            else:
                instance(crystal, loc, r, rng)
        add_chain_curve(pts, y0, 0.008 * ww, gold_mat)

    # Fio do topo, em onda (curva em S) de borda a borda.
    strand([pos(fx, yw) for fx, yw in [(-0.08, 0.20), (0.18, 0.09), (0.5, 0.19), (0.82, 0.09), (1.08, 0.20)]])

    # Em telas mais "baixas" (tablet) os fios de baixo sobem menos, para não invadir a faixa do texto.
    rise = min(1.0, max(0.15, (aspect - 1.5) / 0.72))

    def lift(d):
        return 0.73 + (d - 0.73) * rise

    # Fios de baixo, saindo da medalha para as laterais.
    strand([from_bottom(fx, lift(d)) for fx, d in [(0.40, 0.73), (0.28, 0.77), (0.16, 0.71), (0.03, 0.79), (-0.08, 0.93)]])
    strand([from_bottom(fx, lift(d)) for fx, d in [(0.60, 0.73), (0.72, 0.77), (0.85, 0.70), (0.97, 0.78), (1.08, 0.91)]])

    # Medalha oval ornamentada, no centro, embaixo.
    medal_d = 0.65
    mx, mz = from_bottom(0.5, medal_d)
    hw_m, hh_m = 0.07 * ww, 0.095 * ww
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, location=(mx, y0, mz))
    disc = bpy.context.active_object
    disc.scale = (hw_m, 0.012 * ww, hh_m)
    bpy.ops.object.shade_smooth()
    disc.data.materials.append(gold_mat)
    bpy.ops.mesh.primitive_torus_add(
        major_radius=1.0, minor_radius=0.07, location=(mx, y0 - 0.02, mz), rotation=(math.radians(90), 0, 0)
    )
    rim = bpy.context.active_object
    rim.scale = (hw_m, 0.06 * ww, hh_m)
    rim.data.materials.append(gold_mat)
    # Relevo central: flor de cinco pétalas.
    for k in range(5):
        ang = k * 2 * math.pi / 5 + math.pi / 2
        bpy.ops.mesh.primitive_uv_sphere_add(
            segments=24, ring_count=12, location=(mx + 0.028 * ww * math.cos(ang), y0 - 0.05, mz + 0.028 * ww * math.sin(ang))
        )
        petal = bpy.context.active_object
        petal.scale = (0.016 * ww, 0.008 * ww, 0.016 * ww)
        bpy.ops.object.shade_smooth()
        petal.data.materials.append(gold_mat)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, location=(mx, y0 - 0.06, mz))
    core = bpy.context.active_object
    core.scale = (0.014 * ww, 0.008 * ww, 0.014 * ww)
    bpy.ops.object.shade_smooth()
    core.data.materials.append(gold_mat)

    # Rabicho: duas contas e o crucifixo, pendurados na medalha.
    cx, _ = from_bottom(0.5, 0.0)
    tail_top = from_bottom(0.5, medal_d - 0.075)[1]
    cross_h = 0.21 * ww
    cross_center_z = from_bottom(0.5, 0.175)[1]
    cross_top_z = cross_center_z + cross_h / 2
    add_chain_curve([(cx, tail_top), (cx, cross_top_z)], y0, 0.008 * ww, gold_mat)
    instance(gold, (cx, y0, from_bottom(0.5, 0.51)[1]), r * 0.62, rng, squash=1.0)
    instance(crystal, (cx, y0, from_bottom(0.5, 0.415)[1]), r, rng)

    # Crucifixo dourado com pontas em trevo.
    def part(shape, size, loc, smooth=False, bevel=0.0):
        if shape == "cube":
            bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
        else:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, location=loc)
        obj = bpy.context.active_object
        obj.scale = size
        if smooth:
            bpy.ops.object.shade_smooth()
        obj.data.materials.append(gold_mat)
        if bevel:
            mod = obj.modifiers.new("Chanfro", "BEVEL")
            mod.width = bevel
            mod.segments = 6
        return obj

    h = cross_h
    part("cube", (0.15 * h, 0.07 * h, 0.96 * h), (cx, y0, cross_center_z), bevel=0.02 * h)
    part("cube", (0.62 * h, 0.08 * h, 0.15 * h), (cx, y0 - 0.02, cross_center_z + 0.17 * h), bevel=0.02 * h)
    for dx, dz in [(0, 0.5), (0, -0.5), (-0.31, 0.17), (0.31, 0.17)]:
        part("sphere", (0.1 * h, 0.07 * h, 0.1 * h), (cx + dx * h, y0, cross_center_z + dz * h), smooth=True)
    part("cube", (0.13 * h, 0.09 * h, 0.13 * h), (cx, y0 - 0.05, cross_center_z + 0.17 * h), bevel=0.015 * h).rotation_euler[1] = math.radians(45)


def configure_render(scene, variant, samples):
    width, height = SIZES[variant]
    scene.render.engine = "CYCLES"
    cy = scene.cycles
    cy.device = "CPU"
    cy.samples = samples
    cy.use_denoising = True
    cy.denoiser = "OPENIMAGEDENOISE"
    cy.max_bounces = 8
    cy.transmission_bounces = 8
    cy.caustics_reflective = False
    cy.caustics_refractive = False
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.compression = 15
    if variant == "logo":
        scene.render.film_transparent = True
        scene.render.image_settings.color_mode = "RGBA"
    else:
        scene.render.film_transparent = False
        scene.render.image_settings.color_mode = "RGB"


def main():
    opts = parse_args()
    variant = opts["variant"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    rng = random.Random(2026)

    setup_world(scene)
    if variant.endswith("_discreto"):
        build_background_scene(scene, variant, rng)
    elif variant.endswith("_destaque"):
        build_hero_scene(scene, variant, rng)
    else:
        build_emblem(scene, variant, rng)
    configure_render(scene, variant, opts["samples"])

    if opts["save_blend"]:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opts["save_blend"]))

    out_dir = os.path.abspath(opts["out"])
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, f"{variant}.png")
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print(f"RENDER OK: {out}")


if __name__ == "__main__":
    main()
