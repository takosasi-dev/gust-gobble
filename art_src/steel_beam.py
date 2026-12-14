# 建物の部品: 鉄骨(大きさ 6 m)。赤さび止めの塗られた H 形の梁と、端の留め板とボルト。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 6.0
PPM = 44


def build(kit):
    lw = 2.4 / PPM
    parts = [
        pt.box(kit, "web", (5.8, 0.08, 0.5), (0, 0, 0.35), P["rust"], 0.01, lw, rot=(0, -6, 0)),
        pt.box(kit, "fl_top", (5.8, 0.36, 0.08), (0.03, 0, 0.64), P["rust"], 0.01, lw, rot=(0, -6, 0)),
        pt.box(kit, "fl_bot", (5.8, 0.36, 0.08), (-0.03, 0, 0.06), P["rust"], 0.01, lw, rot=(0, -6, 0)),
        pt.box(kit, "plate", (0.06, 0.4, 0.6), (2.86, 0, 0.66), P["frame"], 0.01, lw, rot=(0, -6, 0)),
    ]
    for k in range(3):
        parts.append(pt.box(kit, f"bolt{k}", (0.12, 0.1, 0.1), (2.6, -0.06, 0.45 + 0.13 * k), P["metal"], 0.02, 0.0))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((288, 112), (0.0, 0.55), PPM)
