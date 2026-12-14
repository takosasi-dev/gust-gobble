# 建物の部品: シャッター(大きさ 3.2 m)。灰色の横の板を並べた物が下で少し丸まり、上に巻き取りの箱。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 3.2
PPM = 80


def build(kit):
    lw = 2.4 / PPM
    parts = [pt.box(kit, "panel", (3.0, 0.08, 2.2), (0, 0, 1.3), P["frame"], 0.02, lw),
             pt.box(kit, "box", (3.2, 0.4, 0.35), (0, 0.05, 2.55), P["metal"], 0.04, lw),
             kit.shape("cyl", "curl", (0.25, 3.0), (0, -0.12, 0.25), P["frame"], line=P["line"], rot=(0, 90, 0))]
    for k in range(9):
        parts.append(pt.box(kit, f"slat{k}", (2.96, 0.04, 0.05), (0, -0.05, 0.4 + k * 0.24), P["wheel"], 0.005, 0.0))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((272, 232), (0.0, 1.35), PPM)
