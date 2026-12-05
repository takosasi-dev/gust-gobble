# ピクニックテーブル(長さ 1.4 m、両側に腰掛け)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 細長いので向きで幅が変わる。卓の上の片寄った所に水筒を置き、表と裏が分かる。0 コマ目は長い辺がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [
        b("top", (1.4, 0.7, 0.05), (0, 0, 0.74), P["wood"], 0.01, 0.018),
        b("seat_f", (1.4, 0.24, 0.04), (0, -0.55, 0.44), P["wood_dark"], 0.008, 0.016),
        b("seat_b", (1.4, 0.24, 0.04), (0, 0.55, 0.44), P["wood_dark"], 0.008, 0.016),
    ]
    for sx in (-0.55, 0.55):  # 左右の脚(A 字)と、腰掛けを支える横木
        parts.append(b(f"leg_f{sx}", (0.06, 0.06, 0.85), (sx, -0.24, 0.38), P["wood_dark"], 0.006, 0.014, rot=(-32, 0, 0)))
        parts.append(b(f"leg_b{sx}", (0.06, 0.06, 0.85), (sx, 0.24, 0.38), P["wood_dark"], 0.006, 0.014, rot=(32, 0, 0)))
        parts.append(b(f"bar{sx}", (0.06, 1.34, 0.05), (sx, 0, 0.4), P["frame"], 0.006, 0.014))
    parts.append(pt.frustum(kit, "bottle", 0.04, 0.04, 0.16, (0.38, -0.12, 0.845), P["can_red"], 0.01))
    parts.append(pt.frustum(kit, "bottle_cap", 0.03, 0.03, 0.03, (0.38, -0.12, 0.94), P["white"], 0.008))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((320, 192), (0.0, 0.48))
