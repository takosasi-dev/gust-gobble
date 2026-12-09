# 都心のクレーン車(長さ 9 m の車体に、斜めの腕。全体で約 13 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 黄色い車体と台の上から右上へ腕が伸び、先から鉤が下がる。前の小さな運転席は右。0 コマ目は腕が右上。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.12
    Y = P["plate"]
    parts = [
        b("carrier", (8.0, 2.5, 1.2), (-0.4, 0, 1.4), Y, 0.08, lw),
        b("cab", (1.4, 1.0, 1.5), (3.0, -0.7, 2.5), Y, 0.06, lw),
        b("cab_win", (0.04, 0.8, 0.6), (3.72, -0.7, 2.8), P["glass"], 0.02, 0.0),
        b("turret", (3.2, 2.2, 1.4), (-1.4, 0, 2.7), Y, 0.08, lw),
        b("weight", (1.0, 2.2, 1.0), (-3.4, 0, 2.6), P["frame"], 0.06, lw),
        pt.bar(kit, "boom", (-0.6, 3.2), (5.6, 10.6), 0.7, Y, depth=0.8, line_w=lw),
        b("cable", (0.05, 0.05, 4.3), (5.75, 0, 8.3), P["frame"], 0.01, 0.04),
        b("hook", (0.5, 0.4, 0.6), (5.75, 0, 6.0), P["frame"], 0.04, lw),
        b("stripe", (7.8, 2.54, 0.2), (-0.4, 0, 1.2), P["line"], 0.02, 0.0),
    ]
    for x in (2.4, 1.0, -2.0, -3.4):
        for y in (-1.0, 1.0):
            parts += pt.wheel(kit, f"w{x}{y}", 0.55, 0.4, (x, y * 1.06, 0.55), P["wheel"], P["metal"], 0.06)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 368), (0.0, 5.55), 32)
