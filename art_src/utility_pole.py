# 住宅街の電柱(高さ 4.0 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 上に腕木と白い碍子、右に変圧器、前に黄色い番号札。0 コマ目は腕木が横に長く見える。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        pt.frustum(kit, "pole", 0.15, 0.11, 4.0, (0, 0, 2.0), P["concrete"], 0.03),
        b("arm", (1.3, 0.1, 0.1), (0, 0, 3.62), P["frame"], 0.01, 0.02),
        pt.frustum(kit, "trans", 0.2, 0.2, 0.5, (0.36, 0, 2.9), P["metal"], 0.022),
        b("trans_arm", (0.26, 0.06, 0.06), (0.18, 0, 3.05), P["frame"], 0.006, 0.014),
        b("plate", (0.22, 0.02, 0.32), (0, -0.14, 1.7), P["plate"], 0.006, 0.012),
    ]
    for x in (-0.55, -0.2, 0.2, 0.55):
        parts.append(pt.frustum(kit, f"ins{x}", 0.04, 0.03, 0.12, (x, 0, 3.73), P["white"], 0.012))
    for i in range(5):
        parts.append(b(f"bolt{i}", (0.16, 0.03, 0.03), (-0.18 if i % 2 else 0.18, 0, 1.9 + i * 0.3), P["frame"], 0.004, 0.01))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((168, 432), (0.0, 2.0), 100)
