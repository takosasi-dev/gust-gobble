# 港の木箱(幅 0.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面にだけ横の板と黄色い印。0 コマ目は印の面がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [b("box", (0.6, 0.48, 0.48), (0, 0, 0.24), P["wood"], 0.012, 0.018)]
    for i, z in enumerate((0.1, 0.38)):
        parts.append(b(f"slat{i}", (0.6, 0.02, 0.06), (0, -0.245, z), P["wood_dark"], 0.004, 0.01))
    parts.append(b("mark", (0.12, 0.012, 0.12), (0.14, -0.25, 0.24), P["plate"], 0.004, 0))
    parts.append(b("post", (0.05, 0.02, 0.48), (-0.27, -0.245, 0.24), P["wood_dark"], 0.004, 0.01))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((144, 96), (0.0, 0.25))
