# 家(大きさ 3.2 m)。平屋に切妻の屋根・煙突・戸・窓 2 つ・植え込み。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 3.2


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 2.2
    fy = -d / 2
    parts.append(b("wall", (2.9, d, 1.9), (0, 0, 0.95), P["panel"], 0.03, lw))
    parts.append(b("base", (3.0, d + 0.06, 0.18), (0, 0, 0.09), P["concrete"], 0.02, lt))
    parts.append(bd.prism(kit, "roof", 2.9, d + 0.2, 0.95, (0, 0, 1.9), P["roof"], lw, overhang=0.15))
    parts.append(b("chimney", (0.3, 0.3, 0.7), (0.75, 0.3, 2.35), P["concrete"], 0.02, lt))
    parts.append(b("door", (0.6, 0.05, 1.2), (0.1, fy - 0.02, 0.69), P["door"], 0.02, lt))
    parts.append(b("knob", (0.07, 0.05, 0.07), (-0.08, fy - 0.06, 0.7), P["plate"], 0.01, 0.0))
    parts.append(b("step", (0.9, 0.3, 0.12), (0.1, fy - 0.12, 0.06), P["concrete"], 0.02, lt))
    panes = bd.windows(kit, parts, "win", [-0.9, 0.95], [1.15], 0.6, 0.5, fy, frame=P["white"], line_w=lt)
    parts.append(kit.shape("ball", "bush", (0.35, 0.25, 0.25), (-0.9, fy - 0.2, 0.22), P["leaf"], line=P["line"]))
    crack = bd.cracks(kit, 2.9, 1.9, fy, 12, n=3) + bd.broken_glass(kit, panes, 1)
    return bd.finish(kit, SIZE, parts, crack)
