"""Renderiza as peças do terço (conta de cristal, conta de ouro, medalha e crucifixo)
com fundo transparente, para o app montar o terço desenhado com imagens de verdade.

Uso (render headless), uma peça por execução:

    blender -b -P tools/blender/render_pecas.py -- --piece conta_cristal --out tools/blender/out

Peças: conta_cristal, conta_ouro, medalha, crucifixo.
Opções: --samples N (padrão 128), --save-blend P.

Reaproveita os materiais e as luzes de render.py. Tudo é gerado do zero e com
semente fixa: rodar de novo produz as mesmas imagens. As luzes vêm do alto à
esquerda, como no desenho do terço no app.
"""

import importlib.util
import math
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("render", os.path.join(HERE, "render.py"))
R = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(R)

# (largura, altura, tamanho do enquadramento ortográfico na maior dimensão)
PIECES = {
    "conta_cristal": (256, 256, 2.6),  # esfera de raio 1: o desenho a ocupa em 1/1,3 do quadro
    "conta_ouro": (256, 256, 2.6),
    "medalha": (384, 512, 3.1),
    "crucifixo": (320, 512, 3.6),
}


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    opts = {"piece": None, "out": "tools/blender/out", "samples": 128, "save_blend": None}
    i = 0
    while i < len(argv):
        key = argv[i]
        if key == "--piece":
            opts["piece"] = argv[i + 1]
        elif key == "--out":
            opts["out"] = argv[i + 1]
        elif key == "--samples":
            opts["samples"] = int(argv[i + 1])
        elif key == "--save-blend":
            opts["save_blend"] = argv[i + 1]
        else:
            raise SystemExit(f"Argumento desconhecido: {key}")
        i += 2
    if opts["piece"] not in PIECES:
        raise SystemExit(f"Peça inválida: {opts['piece']}. Use uma de {sorted(PIECES)}")
    return opts


def shiny_gold():
    return R.principled(
        "OuroBrilhante",
        **{"Base Color": R.lin((0xC4, 0x96, 0x3E)), "Metallic": 1.0, "Roughness": 0.24},
    )


def setup_studio(scene, width, height, ortho_scale):
    """Câmera ortográfica, fundo pérola só visto em refrações e luzes de estúdio."""
    R.setup_world(scene)
    cam, cam_y = R.setup_camera(scene, width, height, ortho_scale=ortho_scale)
    # Fundo pérola atrás: aparece dentro do cristal (refração), mas não no quadro (fundo transparente).
    bd_depth = 40.0
    bpy.ops.mesh.primitive_plane_add(
        size=1, location=(0, cam_y + bd_depth, 0), rotation=(math.radians(90), 0, 0)
    )
    backdrop = bpy.context.active_object
    backdrop.scale = (30, 30, 1)
    backdrop.data.materials.append(R.backdrop_material())
    backdrop.visible_camera = False
    R.add_softbox("LuzTopoEsq", (-9, cam_y + 6, 14), 12, (math.radians(60), 0, math.radians(-35)), 22)
    R.add_softbox("LuzDir", (11, cam_y + 4, -2), 10, (math.radians(90), 0, math.radians(70)), 14)
    R.gradient_softbox("LuzFrontal", (0, cam_y - 3, 0.5), 9)
    return cam_y


def add_part(shape, scale, loc, material, smooth=False, bevel=0.0, rotation=(0.0, 0.0, 0.0)):
    if shape == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    obj.rotation_euler = rotation
    if smooth:
        bpy.ops.object.shade_smooth()
    obj.data.materials.append(material)
    if bevel:
        mod = obj.modifiers.new("Chanfro", "BEVEL")
        mod.width = bevel
        mod.segments = 6
    return obj


def add_torus(major, minor, scale, loc, material):
    """Toro voltado para a câmera. `scale` é (x, espessura em y, z) no mundo."""
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major, minor_radius=minor, location=loc, rotation=(math.radians(90), 0, 0)
    )
    obj = bpy.context.active_object
    # A escala é local e a rotação de 90 graus em X troca os eixos y e z.
    obj.scale = (scale[0], scale[2], scale[1])
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(material)
    return obj


# --------------------------------------------------------------------------- peças


def tinted_crystal():
    """Cristal com leve tom de gelo: destaca do fundo marfim e mostra melhor as facetas."""
    return R.principled(
        "CristalGelo",
        **{
            "Base Color": (0.80, 0.90, 0.98, 1.0),
            "Roughness": 0.02,
            "IOR": 1.55,
            "Transmission Weight": 1.0,
        },
    )


def build_crystal_bead():
    # Mundo mais escuro só para as refrações: dá contraste às facetas.
    bpy.context.scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.45
    proto = R.make_crystal_proto(tinted_crystal())
    obj = proto.copy()
    obj.location = (0, 0, 0)
    obj.scale = (1.0, 0.92, 1.0)
    obj.rotation_euler = (math.radians(24), math.radians(38), math.radians(11))
    R.link(obj)


def build_gold_bead():
    proto = R.make_gold_proto(shiny_gold())
    obj = proto.copy()
    obj.location = (0, 0, 0)
    obj.scale = (1.0, 0.92, 1.0)
    R.link(obj)


def build_medal():
    gold = shiny_gold()
    hw, hh = 1.0, 1.35
    face = -1.0  # a frente da peça fica voltada para a câmera (em -y)

    # Disco levemente abaulado.
    add_part("sphere", (hw, 0.17, hh), (0, 0, 0), gold, smooth=True)
    # Aro externo e aro interno finos.
    add_torus(1.0, 0.08, (hw, 0.8, hh), (0, 0.02 * face, 0), gold)
    add_torus(0.74, 0.03, (hw, 0.8, hh), (0, 0.13 * face, 0), gold)
    # Fio de contas miúdas entre os aros.
    for k in range(32):
        ang = k * 2 * math.pi / 32
        add_part(
            "sphere",
            (0.045, 0.04, 0.045),
            (0.87 * hw * math.cos(ang), 0.12 * face, 0.87 * hh * math.sin(ang)),
            gold,
            smooth=True,
        )
    # Relevo central: flor de cinco pétalas com folhas entre elas.
    for k in range(5):
        ang = k * 2 * math.pi / 5 + math.pi / 2
        add_part(
            "sphere",
            (0.2, 0.1, 0.2),
            (0.3 * math.cos(ang), 0.17 * face, 0.3 * 1.25 * math.sin(ang)),
            gold,
            smooth=True,
        )
        leaf = ang + math.pi / 5
        add_part(
            "sphere",
            (0.07, 0.06, 0.2),
            (0.58 * math.cos(leaf), 0.15 * face, 0.58 * 1.25 * math.sin(leaf)),
            gold,
            smooth=True,
            rotation=(0.0, math.pi / 2 - leaf, 0.0),  # alongada no sentido do raio
        )
    add_part("sphere", (0.14, 0.1, 0.14), (0, 0.21 * face, 0), gold, smooth=True)


def build_cross():
    gold = shiny_gold()
    f = -1.0
    bar = 0.26
    arm_z = 0.5  # altura do braço horizontal

    # Hastes (com chanfro, para pegar reflexos nas quinas).
    add_part("cube", (bar, 0.14, 2.7), (0, 0, 0), gold, bevel=0.06)
    add_part("cube", (1.55, 0.14, bar), (0, 0, arm_z), gold, bevel=0.06)

    def finial(cx, cz, dx, dz):
        """Ponta em trevo: três lóbulos e um losango, apontando na direção (dx, dz)."""
        px, pz = -dz, dx  # perpendicular
        add_part("sphere", (0.2, 0.1, 0.2), (cx + dx * 0.2, 0.0, cz + dz * 0.2), gold, smooth=True)
        for side in (-1, 1):
            add_part(
                "sphere",
                (0.15, 0.09, 0.15),
                (cx + px * side * 0.2 + dx * 0.04, 0.0, cz + pz * side * 0.2 + dz * 0.04),
                gold,
                smooth=True,
            )
        add_part(
            "cube",
            (0.17, 0.1, 0.17),
            (cx - dx * 0.12, 0.04 * f, cz - dz * 0.12),
            gold,
            bevel=0.02,
            rotation=(0.0, math.radians(45), 0.0),
        )

    finial(0, 1.35, 0, 1)
    finial(0, -1.35, 0, -1)
    finial(-0.775, arm_z, -1, 0)
    finial(0.775, arm_z, 1, 0)

    # Rosácea no cruzamento e plaquinha no alto.
    add_part("sphere", (0.2, 0.1, 0.2), (0, 0.1 * f, arm_z), gold, smooth=True)
    add_torus(0.24, 0.045, (1.0, 0.8, 1.0), (0, 0.09 * f, arm_z), gold)
    add_part("cube", (0.55, 0.07, 0.16), (0, 0.1 * f, 0.95), gold, bevel=0.025)


# --------------------------------------------------------------------------- render


def configure_render(scene, width, height, samples):
    scene.render.engine = "CYCLES"
    cy = scene.cycles
    cy.device = "CPU"
    cy.samples = samples
    cy.use_denoising = True
    cy.denoiser = "OPENIMAGEDENOISE"
    cy.max_bounces = 10
    cy.transmission_bounces = 10
    cy.caustics_reflective = False
    cy.caustics_refractive = False
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.compression = 15


def main():
    opts = parse_args()
    piece = opts["piece"]
    width, height, ortho = PIECES[piece]

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    setup_studio(scene, width, height, ortho)
    {
        "conta_cristal": build_crystal_bead,
        "conta_ouro": build_gold_bead,
        "medalha": build_medal,
        "crucifixo": build_cross,
    }[piece]()
    configure_render(scene, width, height, opts["samples"])

    if opts["save_blend"]:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(opts["save_blend"]))

    out_dir = os.path.abspath(opts["out"])
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, f"peca_{piece}.png")
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print(f"RENDER OK: {out}")


if __name__ == "__main__":
    main()
