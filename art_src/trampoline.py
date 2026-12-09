# 庭のトランポリン(直径 2.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 丸い青い縁と黒い布、脚 4 本。片側にだけはしごと黄色い印があり、向きが分かる。0 コマ目ははしごが右。
import math

from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.frustum(kit, "pad", 1.3, 1.3, 0.12, (0, 0, 0.56), P["bucket"], 0.03, segments=40),
        pt.frustum(kit, "mat", 1.1, 1.1, 0.13, (0, 0, 0.57), P["wheel"], 0.0, segments=40),
        pt.box(kit, "mark", (0.2, 0.06, 0.13), (0, -1.28, 0.56), P["plate"], 0.01, 0.0),
    ]
    for i in range(4):
        a = math.radians(45 + 90 * i)
        parts.append(pt.box(kit, f"leg{i}", (0.07, 0.07, 0.52), (1.15 * math.cos(a), 1.15 * math.sin(a), 0.26), P["metal"], 0.008, 0.02))
    for sy in (-0.2, 0.2):
        parts.append(pt.bar(kit, f"rail{sy}", (1.5, 0.0), (1.32, 0.56), 0.05, P["metal"], y=sy, line_w=0.016))
    for i in range(2):
        z = 0.18 + i * 0.2
        parts.append(pt.box(kit, f"step{i}", (0.06, 0.44, 0.04), (1.5 - z * 0.32, 0, z), P["metal"], 0.006, 0.012))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((384, 112), (0.0, 0.33), 120)
