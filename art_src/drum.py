# ドラム缶(高さ 0.9 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 円筒なので、前の白い札と、ふたの端の口金で向きが分かる形にする。0 コマ目は札がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.frustum(kit, "body", 0.28, 0.28, 0.88, (0, 0, 0.44), P["drum"], 0.022),
        pt.frustum(kit, "rib0", 0.29, 0.29, 0.03, (0, 0, 0.3), P["drum"], 0.012),
        pt.frustum(kit, "rib1", 0.29, 0.29, 0.03, (0, 0, 0.6), P["drum"], 0.012),
        pt.frustum(kit, "lid", 0.285, 0.285, 0.025, (0, 0, 0.885), P["metal"], 0.014),
        pt.frustum(kit, "cap", 0.035, 0.035, 0.03, (0.17, 0.05, 0.91), P["metal"], 0.008),
        pt.box(kit, "label", (0.22, 0.02, 0.16), (0, -0.272, 0.45), P["white"], 0.006, 0.01),
        pt.box(kit, "stripe", (0.18, 0.022, 0.03), (0, -0.274, 0.42), P["can_red"], 0.004, 0),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((112, 176), (0.0, 0.47))
