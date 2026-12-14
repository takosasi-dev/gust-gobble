# 建物の部品: 鉄板(大きさ 3.6 m)。倉庫の波板が曲がって外れた物(銀の板に縦の筋、さびの斑)。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 3.6
PPM = 70


def build(kit):
    lw = 2.4 / PPM
    parts = [pt.box(kit, "sheet_a", (1.8, 0.06, 1.6), (-0.85, 0, 0.8), P["metal"], 0.02, lw, rot=(0, 0, 10)),
             pt.box(kit, "sheet_b", (1.8, 0.06, 1.4), (0.85, -0.15, 0.7), P["metal"], 0.02, lw, rot=(0, 6, -14))]
    for i in range(8):
        x = -1.6 + i * 0.45
        parts.append(pt.box(kit, f"rib{i}", (0.07, 0.05, 1.4), (x, -0.06 - (0.12 if x > 0 else 0.0), 0.75), P["frame"], 0.01, 0.0,
                            rot=(0, 0, 10 if x < 0 else -14)))
    parts.append(pt.box(kit, "rust", (0.5, 0.02, 0.35), (-0.4, -0.1, 0.45), P["rust"], 0.02, 0.0, rot=(0, 0, 10)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((280, 152), (0.0, 0.85), PPM)
