# 都心の売店(幅 3.4 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前に赤と白の日よけと窓口、色とりどりの雑誌、上に黄色い看板。左の側面にだけ戸。0 コマ目は窓口がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.035
    parts = [
        b("body", (3.0, 1.6, 2.2), (0, 0, 1.1), P["panel"], 0.04, lw),
        b("roof", (3.2, 1.8, 0.14), (0, 0, 2.27), P["frame"], 0.02, lw),
        b("sign", (2.4, 0.12, 0.45), (0, -0.2, 2.6), P["plate"], 0.02, lw),
        b("sign_text", (1.6, 0.02, 0.16), (0, -0.27, 2.6), P["can_red"], 0.005, 0.0),
        b("window", (2.2, 0.02, 0.8), (0.1, -0.81, 1.35), P["glass"], 0.01, 0.0),
        b("counter", (2.6, 0.4, 0.08), (0.1, -0.98, 0.9), P["wood"], 0.01, lw),
        b("door", (0.02, 0.8, 1.8), (-1.51, 0.1, 0.92), P["wood_dark"], 0.01, 0.02),
    ]
    for i in range(6):
        parts.append(b(f"awn{i}", (0.42, 0.7, 0.06), (-1.05 + i * 0.42, -1.05, 1.95), P["can_red"] if i % 2 == 0 else P["white"], 0.01, 0.016,
                       rot=(-18, 0, 0)))
    for i, c in enumerate(("bucket", "plate", "leaf", "can_red", "bottle_cap", "white", "cone")):
        parts.append(b(f"mag{i}", (0.26, 0.04, 0.34), (-1.0 + i * 0.33, -1.04, 1.1), P[c], 0.004, 0.008, rot=(-15, 0, 0)))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 288), (0.0, 1.42), 92)
