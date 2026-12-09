# Blender で art_src/<物>.py を組み、動きごとに背景透過の連番 PNG を描き出す(トゥーン塗り+裏返した殻の輪郭、真横の平行投影)。
# 物は turntable() で縦軸に 45° ずつ回して 8 方向から撮る。使い方: blender --background --factory-startup --python tools/art/render.py -- <出力> [<物> ...]
# 写し元: knock-chain の tools/art/render.py(コミット 242bcba)。人型の骨(Rig)を外し、turntable と動きごとの fps を足した。
import importlib.util
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
ART_SRC = ROOT / "art_src"
sys.path.insert(0, str(ART_SRC))

PX_PER_M = 160  # 描く大きさ(画面の 2 倍)。画面では 1 m = 80 px(0.6 m のゴミ箱が 48 px)。共通 §5.2
# 大きい物(区域 2〜4 の車・船など)は build() が px_per_m で細かさを下げてよい(シートがテクスチャの上限を超えないように)。
# 画面の大きさは変わらない(pack.py が json の scale を 80 / px_per_m にする)。引いたカメラで見る物なので粗くても目立たない
FPS = 24  # 動きを作る速さ。描き出しは物ごとの step コマ送り


# ---------- 場面 ----------

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.eevee.taa_render_samples = 16
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.image_settings.color_depth = "8"
    sc.view_settings.view_transform = "Standard"  # 材質の色をそのまま写す(Filmic/AgX だと色が寄る)
    sc.view_settings.look = "None"
    sc.render.fps = FPS
    world = bpy.data.worlds.new("world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.35, 0.4, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    sc.world = world
    # 正面やや上からの光(共通 §5.2: 左右反転しても光の向きが変わらない)。光は +Y(奥)へ、下向きに進む
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.0
    sun_obj = bpy.data.objects.new("sun", sun)
    sun_obj.rotation_euler = (math.radians(50), 0, math.radians(-12))
    sc.collection.objects.link(sun_obj)
    return sc


def camera(sc, size_px, center_m, ppm=PX_PER_M):
    """真横(-Y から +Y を見る)の平行投影。size_px は (幅, 高さ)、center_m は画の中心の (x, z)、ppm は 1 m の px。"""
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    w, h = size_px
    cam.ortho_scale = max(w, h) / ppm
    obj = bpy.data.objects.new("cam", cam)
    obj.location = (center_m[0], -20.0, center_m[1])
    obj.rotation_euler = (math.radians(90), 0, 0)
    sc.collection.objects.link(obj)
    sc.camera = obj
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100


def to_px(x_m, z_m, size_px, center_m, ppm=PX_PER_M):
    w, h = size_px
    return [round(w / 2 + (x_m - center_m[0]) * ppm), round(h / 2 - (z_m - center_m[1]) * ppm)]


# ---------- 材質 ----------

def _lin(hexcol):
    h = hexcol.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c) + (1.0,)


_MATS = {}


def toon(hexcol, steps=(0.58, 0.8, 1.0)):
    """影を 3 段に割るトゥーン(Diffuse → Shader to RGB → 段の色 → 元の色に掛ける → 発光)。明るい段で元の色そのもの。"""
    key = (hexcol, steps)
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(f"toon_{hexcol}")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    diff = nt.nodes.new("ShaderNodeBsdfDiffuse")
    s2r = nt.nodes.new("ShaderNodeShaderToRGB")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.0, (steps[0],) * 3 + (1,)
    els[1].position, els[1].color = 0.12, (steps[1],) * 3 + (1,)
    els.new(0.45).color = (steps[2],) * 3 + (1,)
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    mix.inputs[6].default_value = _lin(hexcol)
    emit = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(diff.outputs[0], s2r.inputs[0])
    nt.links.new(s2r.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], mix.inputs[7])
    nt.links.new(mix.outputs[2], emit.inputs[0])
    nt.links.new(emit.outputs[0], out.inputs[0])
    _MATS[key] = m
    return m


def outline_mat(hexcol):
    key = ("outline", hexcol)
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(f"outline_{hexcol}")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs[0].default_value = _lin(hexcol)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(emit.outputs[0], out.inputs[0])
    m.use_backface_culling = True  # 裏返した殻の、こちらを向いた面だけ消える → 縁だけ残る
    _MATS[key] = m
    return m


def outline(obj, hexcol, width_m=0.028):
    """裏返した殻の輪郭(Solidify を外へ・面の向きを逆・2 番目の材質)。"""
    obj.data.materials.append(outline_mat(hexcol))
    mod = obj.modifiers.new("outline", "SOLIDIFY")
    mod.thickness = width_m
    mod.offset = 1.0
    mod.use_flip_normals = True
    mod.material_offset = 1
    mod.use_rim = False


# ---------- 形 ----------

def _link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _smooth(obj):
    for p in obj.data.polygons:
        p.use_smooth = True


def shape(kind, name, size, loc, hexcol, line="#1a1420", rot=(0, 0, 0)):
    """kind: "ball"(size = 半径 (x, y, z))・"box"(size = 寸法、角を丸める)・"cyl"(size = (半径, 長さ))。"""
    import bmesh
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    if kind == "ball":
        bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    elif kind == "box":
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        r = min(size) * 0.3
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=r, segments=4, affect="EDGES", profile=0.5)
    elif kind == "cyl":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=size[0], radius2=size[0], depth=size[1])
    bm.to_mesh(me)
    bm.free()
    obj = _link(bpy.data.objects.new(name, me))
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    _smooth(obj)
    obj.data.materials.append(toon(hexcol))
    if line:
        outline(obj, line)
    return obj


def turntable(objs, start=1, dirs=8):
    """objs を原点の空の親に付け、start から 1 コマごとに縦軸で 360/dirs 度ずつ回す(光とカメラは固定)。
    コマごとにキーを打つので、補間に関係なく角度は等間隔。上から見て反時計回り。"""
    root = _link(bpy.data.objects.new("turn", None))
    for o in objs:
        o.parent = root
    for i in range(dirs):
        root.rotation_euler = (0.0, 0.0, math.radians(360.0 * i / dirs))
        root.keyframe_insert("rotation_euler", index=2, frame=start + i)
    return root


# ---------- 描き出し ----------

def load_thing(name):
    spec = importlib.util.spec_from_file_location(name, ART_SRC / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def render_thing(name, out_root):
    sc = reset()
    _MATS.clear()
    mod = load_thing(name)
    info = mod.build(sys.modules[__name__])  # → {"size_px", "center_m", "pivot_m", "animations": {動き: {start, end, step, loop, marks}}}
    ppm = info.get("px_per_m", PX_PER_M)
    camera(sc, info["size_px"], info["center_m"], ppm)
    pivot = to_px(*info["pivot_m"], info["size_px"], info["center_m"], ppm)
    meta = {"name": name, "size": list(info["size_px"]), "px_per_m": ppm, "animations": {}}
    for anim, a in info["animations"].items():
        folder = out_root / name / anim
        folder.mkdir(parents=True, exist_ok=True)
        for old in folder.glob("*.png"):
            old.unlink()
        frames = []
        src = list(range(a["start"], a["end"] + 1, a.get("step", 2)))
        for i, f in enumerate(src):
            sc.frame_set(f)
            sc.render.filepath = str(folder / f"{i:04d}.png")
            bpy.ops.render.render(write_still=True)
            nxt = src[i + 1] if i + 1 < len(src) else a["end"] + 1
            marks = [m for m, mf in a.get("marks", {}).items() if f <= mf < nxt]  # 印はそのコマが受け持つ時刻の範囲で拾う
            frames.append({"pivot": pivot, "marks": marks})
        meta["animations"][anim] = {"fps": a.get("fps", FPS / a.get("step", 2)), "loop": a["loop"], "frames": frames}
        print(f"RENDER {name}/{anim}: {len(frames)} コマ")
    (out_root / name / "meta.json").write_text(json.dumps(meta, ensure_ascii=False, indent=1), encoding="utf-8")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not argv:
        print("使い方: blender --background --factory-startup --python tools/art/render.py -- <出力> [<物> ...]")
        sys.exit(2)
    out_root = Path(argv[0]).resolve()
    out_root.mkdir(parents=True, exist_ok=True)
    (out_root / ".gdignore").touch()  # 連番を Godot に取り込ませない
    names = argv[1:] or sorted(p.stem for p in ART_SRC.glob("*.py") if p.stem != "palette" and not p.stem.startswith("_"))
    for n in names:
        render_thing(n, out_root)
    print("RENDER_OK", len(names))


main()
