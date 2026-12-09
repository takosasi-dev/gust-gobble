# 都心のバス(長さ 10.5 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 両側に窓の帯、前に大きなガラスと行き先の札、左の側面にだけ扉。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.09
    parts = [
        b("body", (10.4, 2.5, 2.7), (0, 0, 1.65), P["bus"], 0.12, lw),
        b("roof", (10.0, 2.3, 0.2), (0, 0, 3.08), P["white"], 0.06, lw),
        b("band_l", (8.6, 0.03, 0.9), (-0.5, -1.26, 2.2), P["glass"], 0.02, 0.0),
        b("band_r", (8.6, 0.03, 0.9), (-0.5, 1.26, 2.2), P["glass"], 0.02, 0.0),
        b("shield", (0.03, 2.2, 1.4), (5.21, 0, 2.0), P["glass"], 0.02, 0.0),
        b("dest", (0.04, 1.6, 0.3), (5.22, 0, 2.85), P["lamp"], 0.01, 0.0),
        b("door", (1.2, 0.03, 2.0), (3.8, -1.27, 1.3), P["glass"], 0.02, 0.0),
        b("stripe_l", (10.2, 0.03, 0.2), (0, -1.26, 1.2), P["white"], 0.01, 0.0),
        b("stripe_r", (10.2, 0.03, 0.2), (0, 1.26, 1.2), P["white"], 0.01, 0.0),
        b("bumper_f", (0.2, 2.4, 0.3), (5.25, 0, 0.55), P["metal"], 0.03, lw),
    ]
    for x in (3.5, -3.3):
        for y in (-1.0, 1.0):
            parts += pt.wheel(kit, f"w{x}{y}", 0.52, 0.36, (x, y * 1.12, 0.52), P["wheel"], P["metal"], 0.06)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 144), (0.0, 1.6), 38)
