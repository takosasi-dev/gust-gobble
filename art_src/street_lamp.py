# 公園の街灯(高さ 2.7 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 柱の上から片側へ腕が伸び、その先に明かりが下がる。四角い台と腕の向きで向きが分かる。0 コマ目は腕が右へ伸びる。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.box(kit, "base", (0.26, 0.26, 0.24), (0, 0, 0.12), P["frame"], 0.01, 0.016),
        pt.frustum(kit, "pole", 0.055, 0.04, 2.4, (0, 0, 1.44), P["frame"], 0.016),
        pt.box(kit, "arm", (0.5, 0.05, 0.05), (0.23, 0, 2.6), P["frame"], 0.008, 0.012),
        pt.frustum(kit, "shade", 0.14, 0.05, 0.1, (0.44, 0, 2.53), P["frame"], 0.012),
        pt.frustum(kit, "light", 0.1, 0.1, 0.12, (0.44, 0, 2.42), P["lamp"], 0.012),
        pt.box(kit, "plate", (0.1, 0.012, 0.14), (0, -0.05, 1.2), P["plate"], 0.004, 0.006),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((240, 464), (0.0, 1.38))
