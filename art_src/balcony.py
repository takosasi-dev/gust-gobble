# 建物の部品: ベランダ(大きさ 1.8 m)。床の板と銀の手すり(縦の格子)、干したままの布団。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 1.8
PPM = 130


def build(kit):
    lw = 2.4 / PPM
    parts = [pt.box(kit, "floor", (1.8, 0.6, 0.1), (0, 0, 0.05), P["concrete"], 0.02, lw),
             pt.box(kit, "top", (1.8, 0.06, 0.06), (0, -0.27, 0.8), P["metal"], 0.01, lw)]
    for i in range(10):
        parts.append(pt.box(kit, f"bar{i}", (0.04, 0.04, 0.72), (-0.81 + i * 0.18, -0.27, 0.44), P["metal"], 0.008, lw * 0.6))
    parts.append(pt.box(kit, "futon", (0.6, 0.06, 0.4), (0.35, -0.31, 0.66), P["mint"], 0.03, lw, rot=(0, 0, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((256, 136), (0.0, 0.38), PPM)
