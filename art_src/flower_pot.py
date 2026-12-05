# 植木鉢と植物(高さ約 0.35 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 鉢は丸いので、葉の高さ・長さ・向きをばらばらにして 8 方向で絵が変わるようにする。0 コマ目は大きい葉が手前の右にある。
import math

from palette import PALETTE as P


def _frustum(kit, name, r_bot, r_top, h, loc, hexcol, line_w=0.02):
    """下の半径 r_bot・上の半径 r_top の円錐台(kit.shape の円筒は半径が 1 つだけなので、ここで組む)。"""
    import bmesh
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r_bot, radius2=r_top, depth=h)
    bm.to_mesh(me)
    bm.free()
    obj = kit._link(kit.bpy.data.objects.new(name, me))
    obj.location = loc
    kit._smooth(obj)
    obj.data.materials.append(kit.toon(hexcol))
    kit.outline(obj, P["line"], line_w)
    return obj


def build(kit):
    s = kit.shape
    parts = [
        _frustum(kit, "pot", 0.065, 0.085, 0.14, (0, 0, 0.07), P["pot"], 0.016),
        s("cyl", "rim", (0.098, 0.035), (0, 0, 0.1575), P["pot"]),
        s("cyl", "soil", (0.088, 0.01), (0, 0, 0.178), P["soil"], line=None),
        s("cyl", "stem", (0.009, 0.14), (0, 0.01, 0.25), P["leaf_dark"]),
    ]
    # (向き°, 中心までの距離, 高さ, 葉の長さ半径, 上向きの傾き°, 色)  向き 0 = +x、-90 = 手前
    for i, (az, r, z, ln, tilt, col) in enumerate([
        (-50, 0.075, 0.25, 0.085, 28, "leaf"),
        (200, 0.07, 0.29, 0.07, 38, "leaf_dark"),
        (95, 0.06, 0.32, 0.06, 45, "leaf"),
        (-165, 0.05, 0.215, 0.06, 20, "leaf"),
    ]):
        a = math.radians(az)
        leaf = s("ball", f"leaf{i}", (ln, 0.022, 0.03), (r * math.cos(a), r * math.sin(a), z), P[col],
                 rot=(0, -tilt, az))
        leaf.modifiers["outline"].thickness = 0.014
        parts.append(leaf)
    top = s("ball", "bud", (0.025, 0.025, 0.03), (0.01, 0.01, 0.335), P["leaf"])
    top.modifiers["outline"].thickness = 0.014
    parts.append(top)
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (64, 72),
        "center_m": (0.0, 0.18),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
