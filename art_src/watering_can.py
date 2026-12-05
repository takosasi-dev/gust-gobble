# じょうろ(高さ約 0.3 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 丸い胴に、片側へ斜めに伸びる注ぎ口とはす口、反対側の取っ手で向きが分かる。0 コマ目は注ぎ口が右を向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.frustum(kit, "body", 0.1, 0.085, 0.2, (0, 0, 0.1), P["teal"], 0.014),
        pt.frustum(kit, "top", 0.085, 0.05, 0.03, (0, 0, 0.215), P["teal"], 0.01),
        pt.frustum(kit, "spout", 0.018, 0.012, 0.22, (0.15, 0, 0.13), P["teal"], 0.008, rot=(0, 55, 0)),
        pt.frustum(kit, "rose", 0.022, 0.035, 0.04, (0.245, 0, 0.2), P["metal"], 0.008, rot=(0, 55, 0)),
        pt.box(kit, "handle", (0.025, 0.03, 0.14), (-0.11, 0, 0.17), P["teal"], 0.006, 0.008, rot=(0, -25, 0)),
        pt.box(kit, "grip", (0.12, 0.03, 0.025), (-0.06, 0, 0.255), P["teal"], 0.006, 0.008),
        pt.box(kit, "label", (0.07, 0.01, 0.05), (0, -0.096, 0.1), P["white"], 0.004, 0),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((96, 80), (0.0, 0.14))
