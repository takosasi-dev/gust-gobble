# 住宅街の配達のバン(長さ 5.2 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に運転席(白)、後ろに大きな荷箱と赤い帯。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.05
    parts = [
        b("cab", (1.4, 1.85, 1.5), (1.85, 0, 1.1), P["white"], 0.1, lw),
        b("shield", (0.02, 1.6, 0.6), (2.56, 0, 1.48), P["glass"], 0.02, 0.0),
        b("cargo", (3.7, 2.05, 2.05), (-0.75, 0, 1.45), P["panel"], 0.06, lw),
        b("stripe_l", (3.5, 0.02, 0.3), (-0.75, -1.03, 1.35), P["can_red"], 0.01, 0.0),
        b("stripe_r", (3.5, 0.02, 0.3), (-0.75, 1.03, 1.35), P["can_red"], 0.01, 0.0),
        b("door", (0.02, 1.0, 1.6), (-2.61, -0.42, 1.43), P["metal"], 0.01, 0.02),
        b("chassis", (5.1, 1.6, 0.3), (0, 0, 0.5), P["frame"], 0.04, lw),
    ]
    for x in (-1.7, 1.75):
        for y in (-0.98, 0.98):
            parts += pt.wheel(kit, f"w{x}{y}", 0.4, 0.28, (x, y, 0.4), P["wheel"], P["metal"], 0.035)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 200), (0.0, 1.24), 72)
