# 都心の看板(幅 6 m、2 本の柱の上)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 表にだけ広告の絵(空色の地・黄色の四角・赤い字の帯)と前の足場、裏は灰色の無地。0 コマ目は表がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.06
    parts = [
        b("board", (6.0, 0.25, 2.6), (0, 0, 4.0), P["frame"], 0.03, lw),
        b("ad", (5.7, 0.02, 2.3), (0, -0.14, 4.0), P["glass"], 0.01, 0.0),
        b("ad_box", (1.6, 0.02, 1.4), (1.6, -0.16, 3.9), P["plate"], 0.01, 0.0),
        b("ad_text0", (2.8, 0.02, 0.36), (-1.1, -0.16, 4.5), P["can_red"], 0.01, 0.0),
        b("ad_text1", (2.2, 0.02, 0.24), (-1.4, -0.16, 3.8), P["white"], 0.01, 0.0),
        b("walk", (5.6, 0.6, 0.08), (0, -0.4, 2.68), P["metal"], 0.01, lw),
    ]
    for x in (-1.8, 1.8):
        parts.append(b(f"post{x}", (0.3, 0.3, 2.8), (x, 0.1, 1.4), P["metal"], 0.02, lw))
    for x in (-2.0, 0.0, 2.0):
        parts.append(b(f"lamp{x}", (0.1, 0.6, 0.08), (x, -0.4, 5.4), P["frame"], 0.01, 0.03))
        parts.append(b(f"lamp_h{x}", (0.3, 0.2, 0.14), (x, -0.7, 5.36), P["lamp"], 0.01, 0.03))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 368), (0.0, 2.75), 64)
