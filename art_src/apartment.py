# アパート(大きさ 7 m)。平らな屋根の 3 階建て・階ごとの窓とベランダ・外の階段・屋上の水槽。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 7.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 4.0
    fy = -d / 2
    parts.append(b("wall", (6.4, d, 5.9), (0, 0, 2.95), P["apartment"], 0.04, lw))
    parts.append(b("parapet", (6.6, d + 0.1, 0.35), (0, 0, 6.05), P["concrete"], 0.03, lt))
    parts.append(b("tank", (0.9, 0.9, 0.5), (1.9, 0.5, 6.45), P["metal"], 0.05, lt))
    panes = []
    for f, z in enumerate((1.0, 2.9, 4.8)):
        panes += bd.windows(kit, parts, f"win{f}", [-2.2, -0.7, 0.8], [z], 0.9, 0.9, fy, frame=P["white"], line_w=lt)
        if f > 0:
            parts.append(b(f"balc{f}", (4.6, 0.5, 0.5), (-0.7, fy - 0.3, z - 0.6), P["concrete"], 0.03, lt))
    parts.append(b("door", (0.8, 0.05, 1.4), (2.3, fy - 0.02, 0.7), P["door"], 0.02, lt))
    for k in range(6):  # 外の階段(右の端)
        parts.append(b(f"stair{k}", (0.6, 0.5, 0.1), (2.9, fy - 0.3, 0.9 + k * 0.85), P["frame"], 0.01, lt))
    parts.append(b("stairpost", (0.08, 0.08, 5.4), (3.15, fy - 0.5, 2.7), P["frame"], 0.01, lt))
    crack = bd.cracks(kit, 6.4, 5.9, fy, 14, n=3) + bd.broken_glass(kit, panes, 2)
    return bd.finish(kit, SIZE, parts, crack)
