# 公園のパラソル(高さ 1.9 m・傘の直径 1.7 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 傘は 6 枚の赤と白の塗り分け(8 方向で模様がずれる)、台は四角(角度で幅が変わる)。0 コマ目は台の面がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.box(kit, "stand", (0.42, 0.42, 0.08), (0, 0, 0.04), P["frame"], 0.01, 0.016),
        pt.frustum(kit, "pole", 0.025, 0.025, 1.7, (0, 0, 0.93), P["white"], 0.012),
        pt.striped_cone(kit, "canopy", 0.85, 0.36, (0, 0, 1.66), [P["parasol"], P["white"]], segments=6, line_w=0.022),
        pt.frustum(kit, "tip", 0.03, 0.01, 0.1, (0, 0, 1.88), P["parasol"], 0.01),
        pt.box(kit, "crank", (0.04, 0.08, 0.04), (0, -0.04, 1.1), P["frame"], 0.006, 0.008),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((304, 336), (0.0, 0.98))
