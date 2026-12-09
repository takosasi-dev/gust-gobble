# 住宅街の洗濯かご(幅 0.4 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 前の面に穴の列、右寄りに白いタオルが縁に掛かる。0 コマ目は穴の面がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [b("basket", (0.4, 0.3, 0.24), (0, 0, 0.12), P["basket"], 0.02, 0.016)]
    for i, x in enumerate((-0.12, 0.0)):
        parts.append(b(f"hole{i}", (0.07, 0.012, 0.1), (x, -0.152, 0.12), P["bucket_dark"], 0.004, 0))
    parts.append(b("towel_top", (0.12, 0.32, 0.03), (0.12, 0, 0.25), P["white"], 0.008, 0.012))
    parts.append(b("towel_front", (0.12, 0.012, 0.13), (0.12, -0.165, 0.19), P["white"], 0.004, 0.01))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((104, 72), (0.0, 0.13))
