# 住宅街の自転車(長さ 1.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に銀のかご、後ろに荷台。横からは 2 つの輪と三角の枠、前後からは細い板に見える。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    T = P["teal"]
    rear, front, seat, head, crank = (-0.55, 0.33), (0.55, 0.33), (-0.18, 0.82), (0.38, 0.86), (0.0, 0.33)
    parts = pt.wheel(kit, "rw", 0.33, 0.05, (rear[0], 0, rear[1]), P["wheel"], P["metal"], 0.016)
    parts += pt.wheel(kit, "fw", 0.33, 0.05, (front[0], 0, front[1]), P["wheel"], P["metal"], 0.016)
    for i, (a, c) in enumerate(((rear, seat), (seat, crank), (crank, rear), (seat, head), (head, crank), (head, front))):
        parts.append(pt.bar(kit, f"tube{i}", a, c, 0.045, T, line_w=0.012))
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts += [
        b("saddle", (0.24, 0.1, 0.05), (-0.2, 0, 0.88), P["wheel"], 0.01, 0.012),
        b("bar", (0.04, 0.52, 0.04), (0.4, 0, 0.98), P["frame"], 0.006, 0.012),
        b("stem", (0.04, 0.04, 0.14), (0.39, 0, 0.92), P["frame"], 0.006, 0.01),
        b("basket", (0.3, 0.32, 0.2), (0.64, 0, 0.82), P["metal"], 0.01, 0.014),
        b("rack", (0.36, 0.18, 0.03), (-0.5, 0, 0.7), P["frame"], 0.006, 0.012),
        pt.bar(kit, "stay", (-0.4, 0.7), (-0.55, 0.36), 0.03, P["frame"], line_w=0.01),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((304, 184), (0.04, 0.52))
