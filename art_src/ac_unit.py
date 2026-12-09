# 住宅街のエアコンの室外機(幅 0.8 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面の左に丸い吹き出し口、右に細い板の列、右の側面から白い管が出る。0 コマ目は吹き出し口がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("body", (0.8, 0.3, 0.56), (0, 0, 0.33), P["panel"], 0.015, 0.018),
        pt.frustum(kit, "grille", 0.2, 0.2, 0.02, (-0.14, -0.152, 0.33), P["frame"], 0.012, rot=(90, 0, 0)),
        pt.frustum(kit, "hub", 0.05, 0.05, 0.03, (-0.14, -0.158, 0.33), P["metal"], 0.008, rot=(90, 0, 0)),
        pt.frustum(kit, "pipe", 0.025, 0.025, 0.3, (0.48, 0.05, 0.25), P["white"], 0.01, rot=(0, 90, 0)),
    ]
    for i in range(4):
        parts.append(b(f"slat{i}", (0.22, 0.012, 0.03), (0.24, -0.152, 0.2 + i * 0.08), P["metal"], 0.004, 0))
    for x in (-0.3, 0.3):
        parts.append(b(f"foot{x}", (0.06, 0.3, 0.05), (x, 0, 0.025), P["frame"], 0.006, 0.012))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((208, 112), (0.0, 0.33))
