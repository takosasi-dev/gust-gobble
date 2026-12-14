# 建物の台本が使う部品(Phase 5)。建物は幅 = 大きさ(m、当たりの幅)・高さ = 大きさ × 0.9(balance の BUILDING_H)に収める。
# 動きは stand(立っている)と crack(割れる前の揺れ。ひび・割れた窓・足元の瓦礫が出て少し傾く)の 1 コマずつ。ひびは crack の時だけ描く。
# 大きい建物は px_per_m を下げてシートを 512 px 前後に収める(画面の大きさは同じ。pack.py が scale を直す)。
import math

from palette import PALETTE as P

import _parts as pt

H_RATIO = 0.9  # balance.gd の BUILDING_H と同じ
SHEET_PX = 512  # 建物の幅をこの px 前後で描く


def ppm_of(size):
    return min(160, round(SHEET_PX / size))


def prism(kit, name, w, d, h, loc, hexcol, line_w=0.03, overhang=0.0):
    """切妻の屋根(横から見て三角、奥行き d に伸ばした三角柱)。loc は屋根の底の真ん中。"""
    import bmesh
    me = kit.bpy.data.meshes.new(name)
    bm = bmesh.new()
    hw = w / 2 + overhang
    pts = [(-hw, 0.0), (hw, 0.0), (0.0, h)]
    front = [bm.verts.new((x, -d / 2, z)) for x, z in pts]
    back = [bm.verts.new((x, d / 2, z)) for x, z in pts]
    bm.faces.new(front[::-1])
    bm.faces.new(back)
    for i in range(3):
        j = (i + 1) % 3
        bm.faces.new((front[i], front[j], back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    obj = kit._link(kit.bpy.data.objects.new(name, me))
    obj.location = loc
    return pt._finish(kit, obj, [kit.toon(hexcol)], line_w)


def windows(kit, parts, name, xs, zs, w, h, front_y, hexcol=None, frame=None, line_w=0.02):
    """xs × zs の位置に窓(窓枠つき)を並べて parts に足す。返すのは窓の (x, z, 幅, 高さ, 前の面の y) の一覧(割れた窓の位置に使う)。"""
    panes = []
    for i, x in enumerate(xs):
        for k, z in enumerate(zs):
            if frame:
                parts.append(pt.box(kit, f"{name}_f{i}_{k}", (w * 1.12, 0.03, h * 1.12), (x, front_y - 0.005, z), frame, 0.01, line_w))
            parts.append(pt.box(kit, f"{name}_{i}_{k}", (w, 0.03, h), (x, front_y - 0.02, z), hexcol or P["glass"], 0.01, line_w))
            panes.append((x, z, w, h, front_y))
    return panes


def cracks(kit, w, h, front_y, seed, n=3, thick=None):
    """前の面のひび(稲妻形の濃い線)を n 本と、足元の瓦礫。crack のコマだけで見せる物の一覧を返す。"""
    import random
    rng = random.Random(seed)
    t = thick or max(0.04, w * 0.012)
    out = []
    for c in range(n):
        x = (-0.35 + 0.7 * (c + 0.5) / n) * w + rng.uniform(-0.08, 0.08) * w
        z = h * rng.uniform(0.75, 0.95)
        for s in range(4):
            dx = rng.uniform(0.06, 0.12) * w * (1 if s % 2 == 0 else -1)
            dz = -rng.uniform(0.12, 0.2) * h
            length = math.hypot(dx, dz)
            ang = -math.degrees(math.atan2(dz, dx))
            out.append(pt.box(kit, f"crack{c}_{s}", (length, 0.05, t), (x + dx / 2, front_y - 0.06, z + dz / 2), P["line"], t * 0.2, 0.0,
                              rot=(0, ang, 0)))
            x, z = x + dx, z + dz
    for k in range(5):  # 足元の瓦礫
        s = w * rng.uniform(0.04, 0.08)
        out.append(pt.box(kit, f"rubble{k}", (s, s, s * 0.7), (rng.uniform(-0.55, 0.55) * w, front_y - s, s * 0.35), P["concrete"],
                          s * 0.15, max(0.02, s * 0.06), rot=(rng.uniform(-20, 20), rng.uniform(-30, 30), rng.uniform(0, 90))))
    return out


def broken_glass(kit, panes, every=2):
    """割れた窓: every 個に 1 個、窓ガラスの前に濃い色の板を重ねる(crack のコマだけ)。"""
    out = []
    for i, (x, z, w, h, fy) in enumerate(panes):
        if i % every == 0:
            out.append(pt.box(kit, f"broken{i}", (w * 0.85, 0.02, h * 0.85), (x, fy - 0.05, z), P["line"], 0.005, 0.0))
    return out


def finish(kit, size, parts, crack_objs):
    """stand(1 コマ目)と crack(2 コマ目)の描き出しの指定。crack の物は 1 コマ目で隠し、2 コマ目は全体を少し傾ける。"""
    root = kit._link(kit.bpy.data.objects.new("bld", None))
    for o in parts + crack_objs:
        o.parent = root
    for o in crack_objs:
        for fr, hide in ((1, True), (2, False)):
            o.hide_render = hide
            o.keyframe_insert("hide_render", frame=fr)
    for fr, tilt in ((1, 0.0), (2, 2.5)):
        root.rotation_euler = (0.0, math.radians(tilt), 0.0)
        root.keyframe_insert("rotation_euler", index=1, frame=fr)
    ppm = ppm_of(size)
    h = size * H_RATIO
    w_px = round(size * 1.3 * ppm / 2) * 2
    h_px = round((h * 1.12 + 0.2) * ppm / 2) * 2
    return {
        "size_px": (w_px, h_px),
        "center_m": (0.0, h_px / ppm / 2 - 0.1),
        "px_per_m": ppm,
        "pivot_m": (0.0, 0.0),
        "animations": {
            "stand": {"start": 1, "end": 1, "step": 1, "loop": False, "fps": 1},
            "crack": {"start": 2, "end": 2, "step": 1, "loop": False, "fps": 1},
        },
    }
