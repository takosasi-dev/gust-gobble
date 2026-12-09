# Phase 3 から足した物の台本が使う形の部品(角の丸みが小さい箱・円錐台・面ごとに色を変える角錐・2 点を結ぶ棒・車輪)。render.py は "_" で始まる台本を物として描かない。
# 古い 10 種の台本は、それぞれが同じ _box・_frustum を持ったまま(描き直しの差分を出さないため触らない)。
from palette import PALETTE as P


def _finish(kit, obj, mats, line_w):
    kit._smooth(obj)
    for m in mats:
        obj.data.materials.append(m)
    if line_w:
        kit.outline(obj, P["line"], line_w)
        obj.modifiers["outline"].material_offset = len(mats)  # 輪郭の材質は、物の材質の後ろ
    return obj


def box(kit, name, size, loc, hexcol, bevel=0.01, line_w=0.02, rot=(0, 0, 0)):
    """角の丸みを小さくした箱(kit.shape の箱は丸めが大きすぎる)。rot は度。"""
    import math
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
    obj.rotation_euler = [math.radians(a) for a in rot]
    return _finish(kit, obj, [kit.toon(hexcol)], line_w)


def frustum(kit, name, r_bot, r_top, h, loc, hexcol, line_w=0.02, segments=24, rot=(0, 0, 0)):
    """下の半径 r_bot・上の半径 r_top・高さ h の円錐台(r_top 0 で円錐)。loc は真ん中。"""
    import math
    import bmesh
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r_bot, radius2=r_top, depth=h)
    bm.to_mesh(me)
    bm.free()
    obj = kit._link(kit.bpy.data.objects.new(name, me))
    obj.location = loc
    obj.rotation_euler = [math.radians(a) for a in rot]
    return _finish(kit, obj, [kit.toon(hexcol)], line_w)


def striped_cone(kit, name, r, h, loc, colors, segments=6, line_w=0.02):
    """側面を 1 面ずつ colors の色で塗り分けた角錐(パラソルの傘)。底は colors[0]。"""
    import bmesh
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=r, radius2=0.0, depth=h)
    side = 0
    for f in bm.faces:
        if len(f.verts) == 3:
            f.material_index = side % len(colors)
            side += 1
    bm.to_mesh(me)
    bm.free()
    obj = kit._link(kit.bpy.data.objects.new(name, me))
    obj.location = loc
    return _finish(kit, obj, [kit.toon(c) for c in colors], line_w)


def bar(kit, name, p0, p1, thick, hexcol, y=0.0, depth=None, line_w=0.016):
    """真横の面(x, z)で p0 から p1 へ結ぶ角棒(自転車の枠・はしご)。y は奥行きの位置、depth は奥行きの太さ(既定は thick)。"""
    import math
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    length = math.hypot(dx, dz)
    ang = -math.degrees(math.atan2(dz, dx))
    return box(kit, name, (length, depth or thick, thick), ((p0[0] + p1[0]) / 2, y, (p0[1] + p1[1]) / 2), hexcol,
               min(thick, depth or thick) * 0.2, line_w, rot=(0, ang, 0))


def wheel(kit, name, r, width, loc, tire, hub, line_w=0.02):
    """車軸が奥行き(y)を向く車輪 2 個分の部品: タイヤと、手前の面のホイール。[タイヤ, ホイール] を返す。"""
    return [frustum(kit, name, r, r, width, loc, tire, line_w, rot=(90, 0, 0)),
            frustum(kit, name + "_hub", r * 0.55, r * 0.55, width * 1.06, loc, hub, line_w * 0.6, rot=(90, 0, 0))]


def spin(size_px, center_m, px_per_m=160):
    """8 方向の回転(spin の 8 コマ)の描き出しの指定。大きい物は px_per_m を下げる(画面の大きさは同じ、シートが小さくなる)。"""
    return {
        "size_px": size_px,
        "center_m": center_m,
        "px_per_m": px_per_m,
        "pivot_m": (0.0, 0.0),
        "animations": {"spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8}},
    }
