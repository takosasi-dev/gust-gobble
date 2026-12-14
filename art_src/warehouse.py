# 倉庫(大きさ 9 m)。さびた色の波板の壁・ゆるい切妻の屋根・大きなシャッター 2 枚・番号の札。割れる前はひびと瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 9.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 5.0
    fy = -d / 2
    parts.append(b("wall", (8.6, d, 5.6), (0, 0, 2.8), P["rust"], 0.04, lw))
    for i in range(22):  # 波板の筋
        parts.append(b(f"rib{i}", (0.08, 0.04, 5.5), (-4.2 + i * 0.4, fy - 0.02, 2.75), P["vend_dark"], 0.01, 0.0))
    parts.append(bd.prism(kit, "roof", 8.6, d + 0.3, 2.3, (0, 0, 5.6), P["metal"], lw, overhang=0.25))
    for x in (-2.2, 2.2):
        parts.append(b(f"shutter{x}", (3.0, 0.06, 3.6), (x, fy - 0.05, 1.8), P["frame"], 0.02, lt))
        for k in range(9):
            parts.append(b(f"slat{x}{k}", (2.9, 0.04, 0.05), (x, fy - 0.09, 0.3 + k * 0.38), P["wheel"], 0.005, 0.0))
    parts.append(b("plate", (1.2, 0.05, 0.8), (0, fy - 0.05, 4.6), P["white"], 0.02, lt))
    parts.append(b("plate_no", (0.7, 0.05, 0.45), (0, fy - 0.08, 4.6), P["navy"], 0.02, 0.0))
    crack = bd.cracks(kit, 8.6, 5.6, fy, 16, n=4)
    return bd.finish(kit, SIZE, parts, crack)
