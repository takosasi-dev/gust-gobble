# 公園の案内板(幅 1.0 m・高さ 1.2 m、2 本の柱)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 表にだけ地図の絵(白地に緑の縁と色の四角)を付け、裏は無地。0 コマ目は表がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.box(kit, "post_l", (0.06, 0.06, 1.2), (-0.42, 0.02, 0.6), P["frame"], 0.008, 0.016),
        pt.box(kit, "post_r", (0.06, 0.06, 1.2), (0.42, 0.02, 0.6), P["frame"], 0.008, 0.016),
        pt.box(kit, "board", (1.0, 0.04, 0.62), (0, 0, 0.84), P["leaf_dark"], 0.01, 0.02),
        pt.box(kit, "map", (0.86, 0.012, 0.48), (0, -0.024, 0.84), P["panel"], 0.004, 0),
        pt.box(kit, "pond", (0.22, 0.014, 0.14), (-0.18, -0.03, 0.9), P["glass"], 0.004, 0),
        pt.box(kit, "lawn", (0.3, 0.014, 0.12), (0.2, -0.03, 0.76), P["leaf"], 0.004, 0),
        pt.box(kit, "path", (0.7, 0.014, 0.03), (0, -0.031, 0.83), P["cardboard"], 0.004, 0),
        pt.box(kit, "here", (0.05, 0.016, 0.05), (0.28, -0.032, 0.95), P["can_red"], 0.004, 0),
        pt.box(kit, "roof", (1.08, 0.12, 0.05), (0, 0, 1.18), P["wood_dark"], 0.008, 0.016),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((208, 224), (0.0, 0.62))
