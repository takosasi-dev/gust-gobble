# 住宅街の郵便受け(柱つき、高さ 1.0 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面に投入口と黄色い名札、右の側面に黄色い旗。0 コマ目は投入口がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("post", (0.07, 0.07, 0.72), (0, 0.02, 0.36), P["wood_dark"], 0.006, 0.014),
        b("box", (0.36, 0.26, 0.28), (0, 0, 0.86), P["bucket_dark"], 0.02, 0.018),
        b("slot", (0.2, 0.012, 0.03), (-0.04, -0.132, 0.93), P["line"], 0.004, 0),
        b("name", (0.08, 0.012, 0.06), (0.1, -0.132, 0.8), P["plate"], 0.004, 0),
        b("flag_pole", (0.015, 0.02, 0.2), (0.19, 0.04, 0.9), P["metal"], 0.003, 0.008),
        b("flag", (0.015, 0.1, 0.06), (0.19, 0.0, 0.97), P["can_red"], 0.003, 0.008),
        b("lid", (0.38, 0.28, 0.03), (0, 0, 1.0), P["bucket"], 0.008, 0.014),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((96, 184), (0.0, 0.52))
