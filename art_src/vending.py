# 自動販売機(高さ 1.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前面だけにガラス窓・缶の列・ボタン・取り出し口を付け、側面と背面は無地。0 コマ目は前面がこちらを向く。
from palette import PALETTE as P

FRONT = -0.35  # 前面の y


def _box(kit, name, size, loc, hexcol, bevel=0.01, line_w=0.02):
    """角の丸みを小さくした箱(kit.shape の箱は丸めが大きすぎるので、ここで組む)。"""
    import bmesh
    from mathutils import Vector
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=bevel, segments=2, affect="EDGES")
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
    b = lambda *a, **k: _box(kit, *a, **k)
    parts = [
        b("body", (0.8, 0.7, 1.6), (0, 0, 0.8), P["vend"], bevel=0.03, line_w=0.026),
        b("sign", (0.7, 0.02, 0.11), (0, FRONT, 1.5), P["panel"], line_w=0.012),
        b("window", (0.5, 0.02, 0.72), (-0.1, FRONT, 1.0), P["glass"], line_w=0.012),
        b("column", (0.14, 0.02, 0.72), (0.27, FRONT, 1.0), P["vend_dark"], line_w=0.012),
        b("slot", (0.4, 0.02, 0.14), (-0.0, FRONT, 0.3), P["wheel"], line_w=0.012),
        b("coin", (0.06, 0.02, 0.05), (0.27, FRONT, 0.55), P["wheel"], bevel=0.005, line_w=0.008),
    ]
    for i, col in enumerate(("plate", "leaf", "white", "can_red")):  # ボタン
        parts.append(b(f"btn{i}", (0.06, 0.02, 0.04), (0.27, FRONT, 1.28 - i * 0.1), P[col], bevel=0.005, line_w=0.008))
    cols = ["can_red", "bottle_cap", "leaf", "plate", "white"]
    for row, z in enumerate((1.22, 1.0, 0.78)):  # 窓の中の缶(3 段 x 4 本)
        for k in range(4):
            c = cols[(row * 2 + k) % len(cols)]
            parts.append(s("cyl", f"can{row}{k}", (0.032, 0.11), (-0.1 - 0.165 + k * 0.11, FRONT - 0.005, z), P[c], line=None))
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (184, 272),
        "center_m": (0.0, 0.8),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
