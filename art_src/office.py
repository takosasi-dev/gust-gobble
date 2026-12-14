# オフィスビル(大きさ 12 m)。ガラスの窓を格子に並べ、屋上に機械の箱。入口のひさし。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 12.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 7.0
    fy = -d / 2
    parts.append(b("wall", (11.0, d, 10.2), (0, 0, 5.1), P["office"], 0.05, lw))
    panes = bd.windows(kit, parts, "glass", [-4.2 + i * 1.4 for i in range(7)], [2.4 + k * 1.6 for k in range(5)], 1.2, 1.35, fy,
                       line_w=lt)
    parts.append(b("lobby", (5.0, 0.05, 1.6), (0, fy - 0.02, 0.8), P["glass"], 0.02, lt))
    parts.append(b("canopy", (6.0, 1.2, 0.2), (0, fy - 0.5, 1.75), P["frame"], 0.02, lt))
    parts.append(b("cap", (11.2, d + 0.1, 0.3), (0, 0, 10.2), P["frame"], 0.03, lt))
    parts.append(b("roofbox", (2.6, 2.2, 0.5), (2.6, 0.5, 10.6), P["metal"], 0.05, lt))
    parts.append(b("roofbox2", (1.2, 1.2, 0.4), (-3.2, 0.5, 10.55), P["metal"], 0.05, lt))
    crack = bd.cracks(kit, 11.0, 10.2, fy, 17, n=4) + bd.broken_glass(kit, panes, 3)
    return bd.finish(kit, SIZE, parts, crack)
