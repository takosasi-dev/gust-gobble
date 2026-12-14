# 二階建ての家(大きさ 5 m)。1・2 階の窓とベランダ・切妻の屋根・戸。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 5.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 3.2
    fy = -d / 2
    parts.append(b("wall", (4.4, d, 3.05), (0, 0, 1.525), P["house2"], 0.03, lw))
    parts.append(b("band", (4.5, d + 0.04, 0.12), (0, 0, 1.55), P["white"], 0.02, lt))
    parts.append(bd.prism(kit, "roof", 4.4, d + 0.3, 1.45, (0, 0, 3.05), P["roof"], lw, overhang=0.2))
    parts.append(b("door", (0.75, 0.05, 1.3), (1.4, fy - 0.02, 0.65), P["door"], 0.02, lt))
    panes = bd.windows(kit, parts, "win1", [-1.4, 0.1], [0.9], 0.8, 0.7, fy, frame=P["white"], line_w=lt)
    panes += bd.windows(kit, parts, "win2", [-1.4, 0.1, 1.4], [2.3], 0.7, 0.65, fy, frame=P["white"], line_w=lt)
    parts.append(b("balcony", (2.2, 0.5, 0.08), (-0.65, fy - 0.25, 1.8), P["metal"], 0.02, lt))
    for i in range(9):
        parts.append(b(f"rail{i}", (0.05, 0.05, 0.5), (-1.7 + i * 0.26, fy - 0.48, 2.05), P["metal"], 0.01, lt * 0.6))
    parts.append(b("railtop", (2.2, 0.08, 0.06), (-0.65, fy - 0.48, 2.3), P["metal"], 0.01, lt))
    crack = bd.cracks(kit, 4.4, 3.05, fy, 13, n=3) + bd.broken_glass(kit, panes, 2)
    return bd.finish(kit, SIZE, parts, crack)
