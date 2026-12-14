# 物置(大きさ 1.8 m)。板張りの小屋に切妻の屋根・戸・小窓。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 1.8


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm  # 輪郭はシートの上で 2.6 px 前後
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 1.2
    fy = -d / 2
    parts.append(b("wall", (1.6, d, 1.05), (0, 0, 0.525), P["plank"], 0.02, lw))
    for i in range(5):  # 板の継ぎ目
        parts.append(b(f"seam{i}", (0.025, 0.02, 1.0), (-0.64 + i * 0.32, fy - 0.01, 0.52), P["wood_dark"], 0.004, 0.0))
    parts.append(bd.prism(kit, "roof", 1.6, d + 0.1, 0.55, (0, 0, 1.05), P["roof"], lw, overhang=0.1))
    parts.append(b("door", (0.5, 0.04, 0.8), (0.35, fy - 0.02, 0.4), P["door"], 0.01, lt))
    parts.append(b("knob", (0.05, 0.04, 0.05), (0.18, fy - 0.05, 0.42), P["plate"], 0.01, 0.0))
    panes = bd.windows(kit, parts, "win", [-0.4], [0.68], 0.36, 0.26, fy, frame=P["white"], line_w=lt)
    crack = bd.cracks(kit, 1.6, 1.05, fy, 11, n=2) + bd.broken_glass(kit, panes, 1)
    return bd.finish(kit, SIZE, parts, crack)
