# 港の事務所(大きさ 6 m)。紺の 2 階建て・白い窓の帯・屋上の手すりと見張りの小屋・橙の札。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 6.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 3.6
    fy = -d / 2
    parts.append(b("wall", (5.6, d, 4.4), (0, 0, 2.2), P["navy"], 0.04, lw))
    parts.append(b("cabin", (2.0, 2.0, 0.9), (-1.2, 0.3, 4.85), P["white"], 0.04, lw))
    panes = bd.windows(kit, parts, "cabwin", [-1.2], [4.9], 1.5, 0.4, -0.7, line_w=lt)
    for i in range(10):
        parts.append(b(f"rail{i}", (0.05, 0.05, 0.6), (-2.7 + i * 0.6, fy + 0.1, 4.7), P["white"], 0.01, lt * 0.6))
    parts.append(b("railtop", (5.6, 0.06, 0.06), (0, fy + 0.1, 5.0), P["white"], 0.01, lt))
    for z in (1.3, 3.2):
        parts.append(b(f"band{z}", (5.0, 0.05, 1.0), (0, fy - 0.01, z), P["white"], 0.02, lt))
        panes += bd.windows(kit, parts, f"win{z}", [-1.8, -0.6, 0.6, 1.8], [z], 1.0, 0.75, fy - 0.03, line_w=lt)
    parts.append(b("sign", (1.4, 0.05, 0.5), (0, fy - 0.04, 4.05), P["buoy"], 0.02, lt))
    parts.append(b("door", (0.8, 0.05, 1.3), (2.3, fy - 0.03, 0.65), P["metal"], 0.02, lt))
    crack = bd.cracks(kit, 5.6, 4.4, fy, 15, n=3) + bd.broken_glass(kit, panes, 2)
    return bd.finish(kit, SIZE, parts, crack)
