# 公園の木(高さ 3.2 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 幹の上に大きさの違う葉の玉を片寄せて重ね、横の枝を 1 本出す。回すと玉の重なりが変わる。0 コマ目は枝が右へ出る。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    s = kit.shape
    parts = [
        pt.frustum(kit, "trunk", 0.18, 0.11, 1.7, (0, 0, 0.85), P["bark"], 0.022),
        pt.frustum(kit, "branch", 0.05, 0.035, 0.6, (0.3, 0, 1.55), P["bark"], 0.014, rot=(0, 55, 0)),
        s("ball", "crown0", (0.75, 0.65, 0.62), (-0.1, 0.05, 2.35), P["leaf_dark"]),
        s("ball", "crown1", (0.55, 0.5, 0.48), (0.45, -0.1, 2.05), P["leaf"]),
        s("ball", "crown2", (0.5, 0.45, 0.45), (-0.5, -0.15, 2.0), P["leaf"]),
        s("ball", "crown3", (0.42, 0.4, 0.38), (0.15, -0.25, 2.78), P["leaf"]),
        s("ball", "crown4", (0.3, 0.28, 0.28), (0.72, 0.05, 1.75), P["leaf_dark"]),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((432, 544), (0.0, 1.62))
