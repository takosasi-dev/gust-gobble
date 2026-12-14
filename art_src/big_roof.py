# 建物の部品: 大屋根(大きさ 2.4 m)。切妻の屋根の片側が割れた物(瓦の段・破風の板・折れた垂木)。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 2.4
PPM = 100


def build(kit):
    lw = 2.4 / PPM
    parts = [pt.box(kit, "deck", (2.3, 0.08, 1.1), (0, 0.06, 0.6), P["wood_dark"], 0.02, lw)]
    for k in range(5):
        parts.append(pt.box(kit, f"tile{k}", (2.36, 0.1, 0.26), (0, -0.02 - 0.015 * k, 0.15 + k * 0.22), P["roof"], 0.03, lw,
                            rot=(-12, 0, 0)))
    parts.append(pt.box(kit, "barge", (0.1, 0.16, 1.2), (1.18, 0, 0.6), P["white"], 0.02, lw))
    parts.append(pt.box(kit, "rafter", (0.1, 0.1, 0.6), (-0.9, 0.15, 1.28), P["wood"], 0.02, lw, rot=(0, 25, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((280, 176), (0.0, 0.7), PPM)
