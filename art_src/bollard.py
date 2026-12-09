# 港の係船柱(高さ 0.8 m、綱を掛けた)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 頭は少し前へ張り出し、右へ綱が垂れる。0 コマ目は綱が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.frustum(kit, "base", 0.32, 0.3, 0.1, (0, 0, 0.05), P["frame"], 0.02),
        pt.frustum(kit, "body", 0.2, 0.18, 0.56, (0, 0, 0.38), P["frame"], 0.02),
        pt.frustum(kit, "cap", 0.26, 0.3, 0.12, (0.06, 0, 0.72), P["plate"], 0.02),
        pt.bar(kit, "rope0", (0.2, 0.62), (0.5, 0.36), 0.05, P["rope"], line_w=0.012),
        pt.bar(kit, "rope1", (0.5, 0.36), (0.42, 0.04), 0.05, P["rope"], line_w=0.012),
        pt.box(kit, "rope_end", (0.24, 0.12, 0.05), (0.3, -0.05, 0.03), P["rope"], 0.01, 0.012),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((176, 144), (0.0, 0.4))
