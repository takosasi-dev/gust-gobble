# 都心の信号機(高さ 4.4 m、柱から横へ腕が伸びる)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 腕の先に横長の箱と青・黄・赤の灯(前の面だけ)。0 コマ目は腕が右へ伸び、灯がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("base", (0.4, 0.4, 0.2), (0, 0, 0.1), P["concrete"], 0.01, 0.02),
        pt.frustum(kit, "pole", 0.12, 0.1, 4.3, (0, 0, 2.25), P["metal"], 0.025),
        pt.bar(kit, "arm", (0.0, 4.0), (2.2, 4.12), 0.12, P["metal"], line_w=0.02),
        b("head", (1.2, 0.34, 0.42), (1.75, 0, 3.86), P["frame"], 0.04, 0.025),
        b("visor", (1.2, 0.2, 0.06), (1.75, -0.24, 4.1), P["frame"], 0.01, 0.016),
        b("box", (0.3, 0.22, 0.4), (0, -0.16, 1.3), P["metal"], 0.02, 0.016),
    ]
    for i, c in enumerate(("leaf", "plate", "can_red")):
        parts.append(pt.frustum(kit, f"lamp{i}", 0.14, 0.14, 0.04, (1.37 + i * 0.38, -0.18, 3.86), P[c], 0.012, rot=(90, 0, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 400), (0.0, 2.2), 84)
