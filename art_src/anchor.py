# 港に飾った大きな錨(高さ 2.4 m、台の上に立てた)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 縦の軸・上の横棒と輪・下の 2 本の腕と爪。右へ鎖が垂れる。前後からは細い棒に見える。0 コマ目は腕が左右に開く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    F = P["frame"]
    parts = [
        pt.box(kit, "base", (1.2, 0.8, 0.2), (0, 0, 0.1), P["concrete"], 0.02, 0.024),
        pt.bar(kit, "shank", (0, 0.3), (0, 2.1), 0.14, F, line_w=0.02),
        pt.box(kit, "stock", (0.08, 0.9, 0.08), (0, 0, 1.85), F, 0.01, 0.02),
        pt.frustum(kit, "ring", 0.14, 0.14, 0.05, (0, 0, 2.24), F, 0.016, rot=(90, 0, 0)),
        pt.bar(kit, "arm_l", (0, 0.4), (-0.7, 0.85), 0.12, F, line_w=0.02),
        pt.bar(kit, "arm_r", (0, 0.4), (0.7, 0.85), 0.12, F, line_w=0.02),
        pt.bar(kit, "fluke_l", (-0.82, 0.68), (-0.6, 1.04), 0.2, F, depth=0.1, line_w=0.02),
        pt.bar(kit, "fluke_r", (0.82, 0.68), (0.6, 1.04), 0.2, F, depth=0.1, line_w=0.02),
        pt.frustum(kit, "crown", 0.12, 0.12, 0.16, (0, 0, 0.4), F, 0.016, rot=(90, 0, 0)),
    ]
    for i in range(5):
        parts.append(pt.box(kit, f"chain{i}", (0.1, 0.04, 0.14), (0.16 + i * 0.07, 0, 2.15 - i * 0.18), P["metal"], 0.01, 0.01,
                            rot=(0, 30 * (i % 2), 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((232, 304), (0.0, 1.2), 120)
