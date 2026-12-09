# 港の小舟(長さ 4.8 m、台に載せた)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前は反り上がった舳先、後ろに船外機、真ん中に小さな操舵室。0 コマ目は舳先が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.045
    parts = [
        b("hull", (3.4, 1.6, 0.7), (-0.2, 0, 0.85), P["white"], 0.12, lw),
        b("stripe", (3.4, 1.64, 0.12), (-0.2, 0, 0.98), P["navy"], 0.02, 0.0),
        pt.bar(kit, "bow", (1.4, 0.68), (2.3, 1.25), 0.72, P["white"], depth=1.2, line_w=lw),
        b("cabin", (1.0, 1.2, 0.6), (0.2, 0, 1.5), P["panel"], 0.05, lw),
        b("cabin_win", (0.02, 1.0, 0.3), (0.71, 0, 1.55), P["glass"], 0.01, 0.0),
        b("motor", (0.32, 0.32, 0.8), (-2.05, 0, 1.0), P["frame"], 0.04, lw),
        b("motor_top", (0.45, 0.4, 0.3), (-2.05, 0, 1.45), P["wheel"], 0.04, lw),
    ]
    for x in (-1.2, 0.8):
        parts.append(b(f"chock{x}", (0.35, 1.5, 0.5), (x, 0, 0.25), P["wood_dark"], 0.02, lw))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 176), (0.0, 0.9), 76)
