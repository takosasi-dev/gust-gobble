# 住宅街の原付(長さ 1.8 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に風よけと明かり、後ろに白い箱。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = pt.wheel(kit, "rw", 0.25, 0.12, (-0.6, 0, 0.25), P["wheel"], P["metal"], 0.016)
    parts += pt.wheel(kit, "fw", 0.25, 0.12, (0.62, 0, 0.25), P["wheel"], P["metal"], 0.016)
    parts += [
        b("body", (0.8, 0.36, 0.32), (-0.3, 0, 0.5), P["mint"], 0.04, 0.018),
        b("floor", (0.5, 0.3, 0.08), (0.2, 0, 0.36), P["mint"], 0.02, 0.016),
        pt.bar(kit, "shield", (0.48, 0.35), (0.62, 0.98), 0.12, P["mint"], depth=0.42, line_w=0.016),
        b("handle", (0.06, 0.62, 0.05), (0.64, 0, 1.06), P["frame"], 0.008, 0.012),
        b("light", (0.06, 0.16, 0.1), (0.72, 0, 0.94), P["lamp"], 0.01, 0.01),
        b("seat", (0.62, 0.32, 0.1), (-0.28, 0, 0.71), P["wheel"], 0.03, 0.014),
        b("trunk", (0.32, 0.32, 0.26), (-0.58, 0, 0.9), P["white"], 0.03, 0.016),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((320, 200), (0.04, 0.56))
