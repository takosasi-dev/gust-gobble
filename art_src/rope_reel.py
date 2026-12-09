# 港の綱の巻き(直径 1.8 m の木の糸巻き)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 横から見ると大きな丸、前後からは 2 枚の板の間に綱。片側の板にだけ黄色い札、綱の端が右へ垂れる。0 コマ目は札の板がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = []
    for y in (-0.45, 0.45):
        parts.append(pt.frustum(kit, f"flange{y}", 0.9, 0.9, 0.08, (0, y, 0.9), P["wood"], 0.03, segments=32, rot=(90, 0, 0)))
    parts += [
        pt.frustum(kit, "core", 0.62, 0.62, 0.82, (0, 0, 0.9), P["rope"], 0.02, segments=32, rot=(90, 0, 0)),
        pt.frustum(kit, "hub", 0.16, 0.16, 0.1, (0, -0.5, 0.9), P["wood_dark"], 0.012, rot=(90, 0, 0)),
        pt.box(kit, "tag", (0.32, 0.012, 0.18), (0.36, -0.5, 1.3), P["plate"], 0.006, 0.0),
        pt.bar(kit, "end", (0.6, 1.1), (0.95, 0.05), 0.07, P["rope"], line_w=0.014),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((264, 240), (0.0, 0.9), 120)
