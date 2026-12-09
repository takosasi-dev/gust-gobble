# 都心の立て看板(高さ 0.9 m、2 枚の板を山形に立てた)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 表の板にだけ赤い字の帯と黄色い印。横からは山形に見える。0 コマ目は表がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("front", (0.55, 0.03, 0.9), (0, -0.12, 0.44), P["white"], 0.01, 0.016, rot=(-14, 0, 0)),
        b("back", (0.55, 0.03, 0.9), (0, 0.12, 0.44), P["frame"], 0.01, 0.016, rot=(14, 0, 0)),
        b("text0", (0.4, 0.01, 0.08), (0, -0.15, 0.62), P["can_red"], 0.003, 0.0, rot=(-14, 0, 0)),
        b("text1", (0.3, 0.01, 0.06), (-0.04, -0.12, 0.48), P["can_red"], 0.003, 0.0, rot=(-14, 0, 0)),
        b("mark", (0.1, 0.01, 0.1), (0.14, -0.09, 0.3), P["plate"], 0.003, 0.0, rot=(-14, 0, 0)),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((144, 160), (0.0, 0.45))
