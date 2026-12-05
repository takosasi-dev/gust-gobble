# 公園のベンチ(幅 1.1 m、座面と背もたれ、高さ約 0.8 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 背もたれが奥にあるので、後ろ向きかどうかや横向きが一目で分かる。0 コマ目は座面側(背もたれの手前)がこちらを向く。
from palette import PALETTE as P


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
    b = lambda *a, **k: _box(kit, *a, **k)
    parts = []
    for sx in (-0.48, 0.48):  # 左右の脚(前脚は短く、後ろ脚は背もたれまで伸びる)
        parts.append(b(f"leg_f{sx}", (0.05, 0.05, 0.42), (sx, -0.17, 0.21), P["frame"], line_w=0.016))
        parts.append(b(f"leg_b{sx}", (0.05, 0.05, 0.8), (sx, 0.2, 0.4), P["frame"], line_w=0.016))
        parts.append(b(f"rail{sx}", (0.05, 0.42, 0.04), (sx, 0.015, 0.4), P["frame"], line_w=0.016))
    for i, y in enumerate((-0.15, 0.0, 0.15)):  # 座面の板 3 枚
        parts.append(b(f"seat{i}", (1.1, 0.125, 0.035), (0, y, 0.44), P["wood"] if i % 2 == 0 else P["wood_dark"], line_w=0.016))
    for i, z in enumerate((0.56, 0.7)):  # 背もたれの板 2 枚
        parts.append(b(f"back{i}", (1.1, 0.03, 0.11), (0, 0.23, z), P["wood_dark"] if i % 2 == 0 else P["wood"], line_w=0.016))
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (208, 144),
        "center_m": (0.0, 0.4),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
