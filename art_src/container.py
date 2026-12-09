# 港のコンテナ(長さ 6.1 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 側面に縦の溝、後ろの端にだけ 2 枚の扉と銀の掛け金、側面に白い札。0 コマ目は扉が左。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.06
    parts = [b("box", (6.1, 2.44, 2.59), (0, 0, 1.3), P["rust"], 0.04, lw)]
    for i in range(11):
        x = -2.6 + i * 0.52
        for y in (-1.23, 1.23):
            parts.append(b(f"rib{i}{y}", (0.16, 0.03, 2.3), (x, y, 1.3), P["vend_dark"], 0.01, 0.0))
    for y in (-0.6, 0.6):
        parts.append(b(f"door{y}", (0.03, 1.12, 2.4), (-3.07, y, 1.3), P["rust"], 0.02, 0.03))
        parts.append(b(f"bar{y}", (0.05, 0.06, 2.3), (-3.1, y * 0.6, 1.3), P["metal"], 0.01, 0.016))
    parts.append(b("label", (1.2, 0.03, 0.5), (1.4, -1.25, 2.1), P["white"], 0.01, 0.0))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 192), (0.0, 1.3), 62)
