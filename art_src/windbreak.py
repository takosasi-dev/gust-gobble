# 邪魔する物: 防風壁(幅 0.4 m・高さ 4 m。balance の WALL_HALF_PX・WALL_H_PX に合わせる)。大きさに関係なく通れない物なので、
# 黄と黒の斜めの縞(工事の柵の色)で、飲める物・飲めない物のどちらとも違う見た目にする。
# active は立った壁(柱 2 本と横板・上下の縞)、broken(吐いた物が当たって壊れた)は根元から折れて倒れた板と散らばった縞の板。
from palette import PALETTE as P

import _parts as pt

PPM = 64


def build(kit):
    lw = 2.4 / PPM
    b = lambda *a, **k: pt.box(kit, *a, **k)
    up = [b("post_l", (0.12, 0.3, 4.0), (-0.14, 0, 2.0), P["frame"], 0.02, lw),
          b("post_r", (0.12, 0.3, 4.0), (0.14, 0, 2.0), P["frame"], 0.02, lw),
          b("panel", (0.4, 0.2, 3.6), (0, 0, 2.05), P["wall"], 0.02, lw),
          b("foot", (0.7, 0.6, 0.2), (0, 0, 0.1), P["concrete"], 0.03, lw)]
    for k in range(10):  # 黄と黒の縞(手前の面)
        z = 0.45 + k * 0.36
        up.append(b(f"st{k}", (0.42, 0.04, 0.18), (0, -0.12, z), P["plate"] if k % 2 == 0 else P["line"], 0.01, 0.0))
    down = [b("stump", (0.4, 0.3, 0.5), (0, 0, 0.25), P["wall"], 0.02, lw, rot=(0, 8, 0)),
            b("foot2", (0.7, 0.6, 0.2), (0, 0, 0.1), P["concrete"], 0.03, lw),
            b("fallen", (1.9, 0.2, 0.36), (0.85, 0.1, 0.25), P["wall"], 0.02, lw, rot=(0, -6, 0)),
            b("chip_a", (0.42, 0.06, 0.18), (-0.5, -0.1, 0.1), P["plate"], 0.01, lw, rot=(0, 30, 0)),
            b("chip_b", (0.42, 0.06, 0.18), (1.6, -0.15, 0.12), P["line"], 0.01, lw, rot=(0, -20, 0)),
            b("chip_c", (0.3, 0.06, 0.18), (-0.25, -0.2, 0.1), P["plate"], 0.01, lw, rot=(0, -40, 0))]
    for k in range(4):
        down.append(b(f"fst{k}", (0.18, 0.04, 0.38), (0.15 + k * 0.45, -0.02, 0.25), P["plate"] if k % 2 == 0 else P["line"], 0.01, 0.0,
                      rot=(0, -6, 0)))
    for objs, on in ((up, 1), (down, 2)):
        for o in objs:
            for fr in (1, 2):
                o.hide_render = fr != on
                o.keyframe_insert("hide_render", frame=fr)
    return {
        "size_px": (176, 280),
        "center_m": (0.5, 2.1),
        "px_per_m": PPM,
        "pivot_m": (0.0, 0.0),
        "animations": {
            "active": {"start": 1, "end": 1, "step": 1, "loop": False, "fps": 1},
            "broken": {"start": 2, "end": 2, "step": 1, "loop": False, "fps": 1},
        },
    }
