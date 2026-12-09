# 港の浮き輪(柱に掛けた、高さ 0.8 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 輪は赤と白の 4 つ割り、柱は輪の後ろ。横からは細い板に見える。0 コマ目は輪の表がこちらを向く。
import math

from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("post", (0.06, 0.06, 0.8), (0, 0.09, 0.4), P["wood_dark"], 0.006, 0.014),
        pt.frustum(kit, "ring", 0.28, 0.28, 0.09, (0, 0, 0.5), P["buoy"], 0.016, rot=(90, 0, 0)),
        pt.frustum(kit, "hole", 0.13, 0.13, 0.1, (0, 0, 0.5), P["wood_dark"], 0.0, rot=(90, 0, 0)),
    ]
    for i in range(4):
        a = math.radians(45 + 90 * i)
        parts.append(b(f"band{i}", (0.08, 0.1, 0.16), (0.205 * math.cos(a), 0, 0.5 + 0.205 * math.sin(a)), P["white"], 0.006, 0.0,
                       rot=(0, -math.degrees(a) + 90, 0)))
    parts.append(b("plate", (0.14, 0.012, 0.06), (0.0, -0.06, 0.12), P["plate"], 0.004, 0))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((112, 144), (0.0, 0.42))
