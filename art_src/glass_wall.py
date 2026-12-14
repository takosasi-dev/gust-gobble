# 建物の部品: ガラスの壁(大きさ 5 m)。ビルのガラスの面が枠ごと外れた物(2 x 3 の格子、1 枚は割れて抜けている)。8 方向から撮る(spin)。
from palette import PALETTE as P

import _parts as pt

SIZE = 5.0
PPM = 52


def build(kit):
    lw = 2.4 / PPM
    parts = []
    for i in range(3):
        for k in range(2):
            if (i, k) != (2, 1):
                parts.append(pt.box(kit, f"pane{i}{k}", (1.3, 0.05, 1.3), (-1.45 + i * 1.45, 0, 0.75 + k * 1.45), P["glass"], 0.01, lw))
    for i in range(4):
        parts.append(pt.box(kit, f"mul{i}", (0.12, 0.12, 2.95), (-2.18 + i * 1.45, 0.03, 1.48), P["frame"], 0.01, lw))
    for k in range(3):
        parts.append(pt.box(kit, f"tr{k}", (4.4, 0.12, 0.12), (0, 0.03, 0.03 + k * 1.45), P["frame"], 0.01, lw))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((264, 176), (0.0, 1.5), PPM)
