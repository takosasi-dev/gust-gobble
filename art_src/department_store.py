# 百貨店(大きさ 16 m)。横に広い石の壁・階ごとの窓の列・上に大きな看板の帯・1 階は赤白のひさしと飾り窓。割れる前はひびと割れた窓と瓦礫(art_src/_bld.py)。
# 幅は大きさ(当たりの幅)に収め、高さは大きさ × 0.9 まで。1 コマ目は stand、2 コマ目は crack。
from palette import PALETTE as P

import _bld as bd
import _parts as pt

SIZE = 16.0


def build(kit):
    ppm = bd.ppm_of(SIZE)
    lw = 2.6 / ppm
    lt = 1.6 / ppm
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = []
    d = 9.0
    fy = -d / 2
    parts.append(b("wall", (15.2, d, 13.6), (0, 0, 6.8), P["store"], 0.06, lw))
    parts.append(b("cornice", (15.6, d + 0.2, 0.4), (0, 0, 13.6), P["panel"], 0.04, lt))
    parts.append(b("sign", (8.0, 0.1, 1.6), (0, fy - 0.06, 11.8), P["can_red"], 0.04, lt))
    parts.append(b("sign_in", (6.6, 0.1, 0.9), (0, fy - 0.12, 11.8), P["white"], 0.03, 0.0))
    panes = []
    for z in (4.6, 6.9, 9.2):
        panes += bd.windows(kit, parts, f"win{z}", [-6.0 + i * 1.5 for i in range(9)], [z], 1.1, 1.3, fy, frame=P["panel"], line_w=lt)
    for i in range(6):  # 1 階の赤白のひさしと飾り窓
        x = -6.0 + i * 2.4
        parts.append(b(f"awn{i}", (2.2, 1.0, 0.35), (x, fy - 0.45, 2.85), P["can_red"] if i % 2 == 0 else P["white"], 0.03, lt))
        panes += bd.windows(kit, parts, f"show{i}", [x], [1.35], 1.9, 1.9, fy, frame=P["frame"], line_w=lt)
    crack = bd.cracks(kit, 15.2, 13.6, fy, 18, n=5) + bd.broken_glass(kit, panes, 3)
    return bd.finish(kit, SIZE, parts, crack)
