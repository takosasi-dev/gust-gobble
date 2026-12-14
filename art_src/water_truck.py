# 邪魔する物: 放水車(長さ 3 m・高さ 1.4 m。balance の TRUCK_HALF_PX・TRUCK_H_PX に合わせる)。右(+x)が前で、前の放水銃から水を出す。
# active は放水銃が前を向き、屋根の回転灯が点く。stopped(吐いた物が当たって止まった)は放水銃が下を向き、回転灯が消え、横腹がへこむ。
# 左向きは ui が左右反転して描く。水の筋は ui の図形(_draw)。
from palette import PALETTE as P

import _parts as pt

PPM = 120


def build(kit):
    lw = 2.4 / PPM
    lt = 1.5 / PPM
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("chassis", (2.9, 1.3, 0.25), (0, 0, 0.42), P["wheel"], 0.03, lw),
        b("tank", (1.9, 1.2, 0.75), (-0.45, 0, 0.92), P["metal"], 0.12, lw),
        b("band", (1.92, 1.22, 0.12), (-0.45, 0, 0.92), P["can_red"], 0.03, lt),
        b("cab", (0.95, 1.25, 0.95), (1.0, 0, 0.95), P["can_red"], 0.08, lw),
        b("shield", (0.04, 1.0, 0.42), (1.48, 0, 1.12), P["glass"], 0.02, lt),
        b("side_win", (0.5, 0.02, 0.35), (1.0, -0.64, 1.12), P["glass"], 0.02, lt),
        b("stripe", (2.8, 0.02, 0.1), (0, -0.66, 0.62), P["plate"], 0.01, 0.0),
        b("bumper", (0.1, 1.3, 0.16), (1.5, 0, 0.42), P["metal"], 0.02, lt),
        b("mount", (0.2, 0.2, 0.2), (1.4, 0, 1.03), P["frame"], 0.02, lt),
    ]
    for x in (-1.0, 0.95):
        parts += pt.wheel(kit, f"w{x}", 0.3, 0.24, (x, -0.55, 0.3), P["wheel"], P["metal"], lw)
    nozzle_on = b("nozzle_on", (0.5, 0.12, 0.12), (1.62, 0, 1.03), P["frame"], 0.02, lt)
    nozzle_off = b("nozzle_off", (0.5, 0.12, 0.12), (1.52, 0, 0.88), P["frame"], 0.02, lt, rot=(0, 50, 0))
    lamp_on = b("lamp_on", (0.3, 0.3, 0.16), (1.0, 0, 1.5), P["plate"], 0.05, lt)
    lamp_off = b("lamp_off", (0.3, 0.3, 0.16), (1.0, 0, 1.5), P["frame"], 0.05, lt)
    dent = b("dent", (0.5, 0.02, 0.3), (-0.6, -0.62, 0.95), P["frame"], 0.04, 0.0, rot=(0, 15, 0))
    for o, on in ((nozzle_on, 1), (lamp_on, 1), (nozzle_off, 2), (lamp_off, 2), (dent, 2)):
        for fr in (1, 2):
            o.hide_render = fr != on
            o.keyframe_insert("hide_render", frame=fr)
    return {
        "size_px": (432, 216),
        "center_m": (0.15, 0.8),
        "px_per_m": PPM,
        "pivot_m": (0.0, 0.0),
        "animations": {
            "active": {"start": 1, "end": 1, "step": 1, "loop": False, "fps": 1},
            "stopped": {"start": 2, "end": 2, "step": 1, "loop": False, "fps": 1},
        },
    }
