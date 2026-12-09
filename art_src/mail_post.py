# 都心の郵便ポスト(高さ 1.3 m、赤い四角の箱)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面に 2 つの投入口と白い札、右の側面に白い時刻の札。0 コマ目は投入口がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("leg", (0.22, 0.22, 0.26), (0, 0, 0.13), P["frame"], 0.01, 0.016),
        b("body", (0.46, 0.4, 0.92), (0, 0, 0.72), P["can_red"], 0.04, 0.02),
        pt.frustum(kit, "top", 0.26, 0.18, 0.12, (0, 0, 1.24), P["can_red"], 0.018),
        b("slot0", (0.15, 0.012, 0.04), (-0.1, -0.203, 1.0), P["line"], 0.004, 0.0),
        b("slot1", (0.15, 0.012, 0.04), (0.1, -0.203, 1.0), P["line"], 0.004, 0.0),
        b("plate", (0.3, 0.012, 0.18), (0, -0.203, 0.7), P["white"], 0.004, 0.0),
        b("time", (0.012, 0.2, 0.26), (0.233, 0, 0.75), P["white"], 0.004, 0.0),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((112, 224), (0.0, 0.65))
