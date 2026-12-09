# 港の漁船(長さ 9 m、台に載せた)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前は反り上がった舳先、後ろ寄りに操舵室、前寄りに帆柱と旗。0 コマ目は舳先が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.08
    parts = [
        b("hull", (6.6, 2.6, 1.6), (-0.5, 0, 1.4), P["white"], 0.2, lw),
        b("bottom", (6.4, 2.62, 0.4), (-0.5, 0, 0.75), P["vend_dark"], 0.06, 0.0),
        b("rail", (6.6, 2.64, 0.16), (-0.5, 0, 2.15), P["navy"], 0.03, 0.0),
        pt.bar(kit, "bow", (2.6, 1.3), (4.1, 2.4), 1.5, P["white"], depth=1.8, line_w=lw),
        b("house", (2.0, 2.0, 1.6), (-1.9, 0, 3.0), P["panel"], 0.08, lw),
        b("house_win", (0.03, 1.7, 0.5), (-0.89, 0, 3.3), P["glass"], 0.02, 0.0),
        b("house_roof", (2.3, 2.2, 0.12), (-1.9, 0, 3.85), P["navy"], 0.03, lw),
        pt.frustum(kit, "mast", 0.08, 0.06, 3.0, (1.0, 0, 3.6), P["frame"], 0.03),
        b("boom", (2.0, 0.08, 0.08), (0.1, 0, 3.4), P["frame"], 0.01, 0.03),
        b("flag", (0.6, 0.03, 0.4), (1.35, 0, 4.85), P["can_red"], 0.01, 0.03),
        b("lamp", (0.16, 0.16, 0.2), (-1.9, 0, 4.0), P["lamp"], 0.02, 0.02),
    ]
    for x in (-3.0, 0.0, 2.4):
        parts.append(b(f"chock{x}", (0.5, 2.2, 0.6), (x, 0, 0.3), P["wood_dark"], 0.03, lw))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 248), (0.0, 2.58), 44)
