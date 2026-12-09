# 都心のダンプカー(長さ 8 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に橙の運転席、後ろに土を積んだ荷台。車輪は 3 列。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.07
    parts = [
        b("chassis", (7.6, 2.0, 0.5), (0, 0, 0.85), P["frame"], 0.04, lw),
        b("cab", (1.9, 2.4, 2.1), (2.9, 0, 2.05), P["cone"], 0.1, lw),
        b("shield", (0.03, 2.0, 0.8), (3.86, 0, 2.5), P["glass"], 0.02, 0.0),
        b("win_l", (1.0, 0.03, 0.7), (3.0, -1.21, 2.5), P["glass"], 0.02, 0.0),
        b("bed", (5.0, 2.5, 1.5), (-1.3, 0, 1.85), P["cone"], 0.06, lw),
        b("bed_rim", (5.1, 2.6, 0.12), (-1.3, 0, 2.62), P["frame"], 0.02, lw),
        pt.frustum(kit, "dirt", 1.3, 0.5, 0.7, (-1.3, 0, 2.9), P["soil"], lw, segments=12),
        b("bumper", (0.2, 2.3, 0.3), (3.9, 0, 0.75), P["metal"], 0.02, lw),
    ]
    for x in (2.9, -1.0, -2.5):
        for y in (-1.0, 1.0):
            parts += pt.wheel(kit, f"w{x}{y}", 0.55, 0.4, (x, y * 1.05, 0.55), P["wheel"], P["metal"], 0.05)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 176), (0.0, 1.62), 48)
