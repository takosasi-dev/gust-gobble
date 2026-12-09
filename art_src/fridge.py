# 粗大ごみに出た冷蔵庫(高さ 1.9 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面に上下 2 枚の扉と右側の取っ手、黄色い札。0 コマ目は扉がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("body", (0.7, 0.65, 1.9), (0, 0, 0.95), P["white"], 0.03, 0.022),
        b("door_up", (0.66, 0.02, 0.56), (0, -0.33, 1.56), P["panel"], 0.01, 0.012),
        b("door_lo", (0.66, 0.02, 1.16), (0, -0.33, 0.66), P["panel"], 0.01, 0.012),
        b("handle_up", (0.04, 0.05, 0.3), (0.27, -0.36, 1.45), P["metal"], 0.008, 0.01),
        b("handle_lo", (0.04, 0.05, 0.4), (0.27, -0.36, 1.0), P["metal"], 0.008, 0.01),
        b("tag", (0.18, 0.012, 0.12), (-0.14, -0.345, 1.1), P["plate"], 0.004, 0),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((176, 288), (0.0, 0.95), 140)
