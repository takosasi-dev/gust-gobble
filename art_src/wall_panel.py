# 建物の部品: 壁の板(大きさ 0.9 m)。縦の板を 4 枚並べて横の桟で留めた物、角に釘。8 方向から撮る(spin)。0 コマ目は桟の無い面がこちらを向く。
from palette import PALETTE as P

import _parts as pt

SIZE = 0.9


def build(kit):
    parts = []
    for i in range(4):
        parts.append(pt.box(kit, f"plank{i}", (0.2, 0.05, 0.72 - 0.04 * (i % 2)), (-0.315 + i * 0.21, 0, 0.36), P["plank"], 0.01, 0.016))
    for z in (0.16, 0.56):
        parts.append(pt.box(kit, f"bar{z}", (0.86, 0.04, 0.08), (0, 0.045, z), P["wood_dark"], 0.01, 0.014))
    parts.append(pt.box(kit, "nail", (0.04, 0.04, 0.04), (-0.33, -0.03, 0.62), P["metal"], 0.008, 0.0))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((160, 144), (0.0, 0.38))
