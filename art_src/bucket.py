# バケツ(高さ約 0.4 m、取っ手込み)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 胴は丸いので、取っ手の弧(横から見ると細くなる)・前の注ぎ口・前の白い札で向きが分かる形にする。0 コマ目は札と注ぎ口がこちらを向く。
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
        _frustum(kit, "body", 0.11, 0.145, 0.3, (0, 0, 0.15), P["bucket"], 0.02),
        s("cyl", "rim", (0.15, 0.025), (0, 0, 0.3125), P["bucket_dark"]),
        s("box", "spout", (0.07, 0.05, 0.022), (0, -0.15, 0.31), P["bucket_dark"]),
        s("box", "label", (0.1, 0.012, 0.07), (0, -0.131, 0.17), P["white"]),
    ]
    # 取っ手: 横に開いた半楕円の弧(x 方向に ±0.14、高さ 0.09)を 6 本の細い円筒でつなぐ
    pts = [(0.14 * math.cos(math.radians(a)), 0.31 + 0.09 * math.sin(math.radians(a))) for a in range(0, 181, 30)]
    for i in range(len(pts) - 1):
        (x0, z0), (x1, z1) = pts[i], pts[i + 1]
        dx, dz = x1 - x0, z1 - z0
        parts.append(s("cyl", f"handle{i}", (0.008, math.hypot(dx, dz) + 0.01), ((x0 + x1) / 2, 0, (z0 + z1) / 2),
                           P["metal"], rot=(0, math.degrees(math.atan2(dx, dz)), 0)))
    for o in parts[4:]:
        o.modifiers["outline"].thickness = 0.01
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (80, 80),
        "center_m": (0.0, 0.2),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
