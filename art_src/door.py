# 建物の部品: 戸(大きさ 0.7 m)。青い戸に窓と取っ手、裏は無地。8 方向から撮る(spin)。0 コマ目は取っ手の面がこちらを向く。
from palette import PALETTE as P

import _parts as pt

SIZE = 0.7


def build(kit):
    parts = [
        pt.box(kit, "leaf", (0.42, 0.05, 0.7), (0, 0, 0.35), P["door"], 0.01, 0.018),
        pt.box(kit, "win", (0.24, 0.02, 0.18), (0, -0.03, 0.52), P["glass"], 0.006, 0.012),
        pt.box(kit, "knob", (0.05, 0.05, 0.05), (0.14, -0.04, 0.33), P["plate"], 0.01, 0.0),
        pt.box(kit, "kick", (0.42, 0.02, 0.08), (0, -0.03, 0.05), P["metal"], 0.006, 0.01),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((128, 136), (0.0, 0.36))
