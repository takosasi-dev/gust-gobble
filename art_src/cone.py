# 三角コーン(高さ約 0.7 m、四角い台座つき)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 円錐は丸いので、四角い台座(角度で幅が変わる)と前の黄色いステッカーで向きが分かる形にする。0 コマ目はステッカーが前に来る。
import math

from palette import PALETTE as P

R_BOT, R_TOP, Z0, H = 0.12, 0.03, 0.03, 0.62  # 円錐の下の半径・上の半径・下端の高さ・高さ


def _r(z):
    return R_BOT - (R_BOT - R_TOP) * (z - Z0) / H


def _frustum(kit, name, z0, z1, hexcol, grow=0.0, line_w=0.02):
    """高さ z0〜z1 の円錐台(円錐の表面から grow だけ外へ)。kit.shape の円筒は半径が 1 つだけなので、ここで組む。"""
    import bmesh
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=_r(z0) + grow, radius2=_r(z1) + grow, depth=z1 - z0)
    bm.to_mesh(me)
    bm.free()
    obj = kit._link(kit.bpy.data.objects.new(name, me))
    obj.location = (0, 0, (z0 + z1) / 2)
    kit._smooth(obj)
    obj.data.materials.append(kit.toon(hexcol))
    if line_w:
        kit.outline(obj, P["line"], line_w)
    return obj


def build(kit):
    s = kit.shape
    slope = math.degrees(math.atan((R_BOT - R_TOP) / H))
    parts = [
        s("box", "base", (0.34, 0.34, 0.03), (0, 0, 0.015), P["wheel"]),
        _frustum(kit, "body", Z0, Z0 + H, P["cone"]),
        _frustum(kit, "band1", 0.3, 0.38, P["white"], 0.004, 0),
        _frustum(kit, "band2", 0.43, 0.49, P["white"], 0.004, 0),
        s("ball", "tip", (0.034, 0.034, 0.03), (0, 0, 0.655), P["cone"]),
        s("box", "sticker", (0.07, 0.012, 0.09), (0, -(_r(0.17) + 0.004), 0.17), P["plate"], line=None, rot=(-slope, 0, 0)),
    ]
    parts[0].modifiers["outline"].thickness = 0.016
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (88, 128),
        "center_m": (0.0, 0.35),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
