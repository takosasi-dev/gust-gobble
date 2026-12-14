# 建物の部品: 屋根の板(大きさ 1.0 m)。瓦の段を重ねた赤い板と裏の下地の板。8 方向から撮る(spin)。0 コマ目は瓦の面がこちらを向く。
from palette import PALETTE as P

import _parts as pt

SIZE = 1.0


def build(kit):
    parts = [pt.box(kit, "base", (0.95, 0.06, 0.6), (0, 0.04, 0.32), P["wood_dark"], 0.01, 0.018, rot=(0, 0, 0))]
    for k in range(4):
        parts.append(pt.box(kit, f"tile{k}", (0.98, 0.07, 0.17), (0, -0.02 - 0.012 * k, 0.1 + k * 0.145), P["roof"], 0.02, 0.016,
                            rot=(-12, 0, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((176, 128), (0.0, 0.34))
