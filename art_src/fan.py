# 邪魔する物: 大型扇風機(頭の幅 1.5 m・頭の中心の高さ 2.5 m。balance の FAN_HALF_PX・FAN_H_PX に合わせる)。右(+x)へ風を出す。
# 真横からだと羽が見えないので、頭を斜め手前へ向けて丸い網と 3 枚の羽が見えるようにする。spin は羽を 30° ずつ回した 4 コマ(3 枚羽なので 4 コマで 1 周に見える)。
# 左向きは ui が左右反転して描く。風の筋は ui の図形(_draw)。
import math

from palette import PALETTE as P

import _parts as pt

PPM = 64


def build(kit):
    lw = 2.4 / PPM
    lt = 1.5 / PPM
    b = lambda *a, **k: pt.box(kit, *a, **k)
    s = kit.shape
    parts = [b("base", (1.2, 1.0, 0.2), (0, 0, 0.1), P["frame"], 0.04, lw),
             pt.frustum(kit, "pole", 0.08, 0.08, 2.3, (0, 0, 1.25), P["metal"], lw)]
    head = kit._link(kit.bpy.data.objects.new("head", None))
    head.location = (0, 0, 2.5)
    head.rotation_euler = (0, 0, math.radians(-50))
    rotor = kit._link(kit.bpy.data.objects.new("rotor", None))
    rotor.parent = head
    rotor.location = (0.18, 0, 0)
    local = [s("cyl", "motor", (0.24, 0.45), (-0.2, 0, 0), P["frame"], line=P["line"], rot=(0, 90, 0)),
             s("ball", "hub", (0.12, 0.12, 0.12), (0.3, 0, 0), P["can_red"], line=P["line"])]
    for k in range(20):  # 網の丸い縁(短い棒を輪に並べる)
        a = math.tau * k / 20
        local.append(b(f"rim{k}", (0.08, 0.08, 0.26), (0.32, 0.72 * math.cos(a), 0.72 * math.sin(a)), P["metal"], 0.01, lt,
                       rot=(math.degrees(a), 0, 0)))
    for o in local:
        o.parent = head
    for i in range(3):
        arm = kit._link(kit.bpy.data.objects.new(f"arm{i}", None))
        arm.parent = rotor
        arm.rotation_euler = (math.radians(120 * i), 0, 0)
        blade = s("ball", f"blade{i}", (0.03, 0.17, 0.34), (0, 0, 0.38), P["white"], line=P["line"])
        blade.parent = arm
        blade.rotation_euler = (0, 0.3, 0)
    for k in range(6):  # 網の筋(手前)
        bar = b(f"grill{k}", (0.03, 0.03, 1.44), (0.38, 0, 0), P["metal"], 0.005, lt * 0.6, rot=(30 * k, 0, 0))
        bar.parent = head
    for f in range(4):
        rotor.rotation_euler = (math.radians(30 * f), 0, 0)
        rotor.keyframe_insert("rotation_euler", index=0, frame=1 + f)
    return {
        "size_px": (144, 224),
        "center_m": (0.05, 1.7),
        "px_per_m": PPM,
        "pivot_m": (0.0, 0.0),
        "animations": {"spin": {"start": 1, "end": 4, "step": 1, "loop": True, "fps": 16}},
    }
