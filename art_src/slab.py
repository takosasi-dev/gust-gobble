# 建物の部品: 床板(大きさ 3 m)。割れたコンクリートの板と、端から出た鉄筋。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 3.0
PPM = 80


def build(kit):
    lw = 2.4 / PPM
    parts = [
        pt.box(kit, "slab", (2.6, 1.4, 0.35), (-0.15, 0, 0.3), P["concrete"], 0.04, lw, rot=(0, -8, 0)),
        pt.box(kit, "chip", (0.6, 0.9, 0.3), (1.25, 0.1, 0.5), P["concrete"], 0.04, lw, rot=(0, -20, 15)),
    ]
    for k in range(3):
        parts.append(pt.box(kit, f"rebar{k}", (0.5, 0.04, 0.04), (1.45, -0.4 + k * 0.4, 0.25 + 0.06 * k), P["rust"], 0.008, lw * 0.6,
                            rot=(0, -15 + 10 * k, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((272, 144), (0.0, 0.42), PPM)
