# 段ボール箱(0.45 x 0.34 x 0.3 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 長い面と短い面で幅が違い、前の面だけにテープと札、横の面だけに別の札を付けて向きが分かる形にする。0 コマ目は長い面(テープ)がこちらを向く。
from palette import PALETTE as P


def _box(kit, name, size, loc, hexcol, bevel=0.012, line_w=0.02):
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
    parts = [
        b("body", (0.45, 0.34, 0.28), (0, 0, 0.14), P["cardboard"]),
        b("lid", (0.47, 0.36, 0.035), (0, 0, 0.2975), P["cardboard_dark"]),
        b("tape", (0.07, 0.012, 0.3), (0, -0.172, 0.15), P["tape"], bevel=0.004, line_w=0.008),
        b("mark", (0.1, 0.012, 0.07), (-0.13, -0.172, 0.08), P["plate"], bevel=0.004, line_w=0.008),
        b("side", (0.012, 0.14, 0.1), (0.228, 0.03, 0.15), P["white"], bevel=0.004, line_w=0.008),
        b("side_mark", (0.012, 0.05, 0.05), (0.228, -0.09, 0.07), P["wheel"], bevel=0.004, line_w=0.008),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (104, 64),
        "center_m": (0.0, 0.16),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
