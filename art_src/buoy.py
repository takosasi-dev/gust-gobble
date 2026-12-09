# 港のブイ(高さ 1.4 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 浮き(赤と白の帯)の上に籠と明かり。片側にだけ反射板、前に番号札。0 コマ目は番号札が前、反射板が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        pt.frustum(kit, "float", 0.5, 0.4, 0.5, (0, 0, 0.25), P["buoy"], 0.022),
        pt.frustum(kit, "band", 0.47, 0.44, 0.12, (0, 0, 0.3), P["white"], 0.0),
        pt.frustum(kit, "deck", 0.32, 0.32, 0.06, (0, 0, 0.53), P["frame"], 0.016),
        pt.frustum(kit, "light", 0.08, 0.06, 0.14, (0, 0, 1.33), P["lamp"], 0.012),
        b("plate", (0.2, 0.012, 0.12), (0, -0.46, 0.25), P["white"], 0.004, 0.008),
        b("reflector", (0.04, 0.22, 0.22), (0.34, 0, 1.0), P["metal"], 0.006, 0.012),
        b("ref_arm", (0.12, 0.03, 0.03), (0.26, 0, 1.0), P["frame"], 0.004, 0.008),
    ]
    for x, y in ((0.2, 0.2), (-0.2, 0.2), (0.2, -0.2), (-0.2, -0.2)):
        parts.append(b(f"cage{x}{y}", (0.04, 0.04, 0.72), (x, y, 0.92), P["buoy"], 0.006, 0.012))
    parts.append(b("cage_top", (0.46, 0.46, 0.05), (0, 0, 1.26), P["buoy"], 0.01, 0.014))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((176, 240), (0.0, 0.7))
