# 港のフォークリフト(長さ 3.2 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に柱と 2 本の爪、後ろに重り、上に屋根の枠。0 コマ目は爪が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    Y = P["plate"]
    parts = [
        b("body", (1.7, 1.1, 0.8), (0.0, 0, 0.7), Y, 0.04, 0.028),
        b("weight", (0.4, 1.1, 0.7), (-0.95, 0, 0.75), P["frame"], 0.04, 0.028),
        b("seat", (0.4, 0.5, 0.35), (-0.25, 0, 1.25), P["wheel"], 0.03, 0.02),
        b("roof", (1.3, 1.1, 0.06), (-0.05, 0, 2.15), P["frame"], 0.01, 0.02),
        b("mast_l", (0.1, 0.12, 2.4), (0.95, -0.4, 1.2), P["frame"], 0.01, 0.02),
        b("mast_r", (0.1, 0.12, 2.4), (0.95, 0.4, 1.2), P["frame"], 0.01, 0.02),
        b("carriage", (0.08, 0.9, 0.5), (1.04, 0, 0.45), P["metal"], 0.01, 0.02),
        b("fork_l", (1.1, 0.12, 0.06), (1.6, -0.3, 0.18), P["metal"], 0.01, 0.018),
        b("fork_r", (1.1, 0.12, 0.06), (1.6, 0.3, 0.18), P["metal"], 0.01, 0.018),
        b("lamp", (0.08, 0.12, 0.08), (0.7, 0, 2.22), P["can_red"], 0.01, 0.01),
    ]
    for x in (-0.55, 0.65):
        for y in (-0.48, 0.48):
            parts.append(b(f"post{x}{y}", (0.06, 0.06, 1.0), (x, y, 1.65), P["frame"], 0.006, 0.014))
            parts += pt.wheel(kit, f"w{x}{y}", 0.3, 0.2, (x, y * 1.08, 0.3), P["wheel"], P["metal"], 0.022)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 232), (0.0, 1.18), 90)
