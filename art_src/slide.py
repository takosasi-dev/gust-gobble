# 公園のすべり台(長さ 2.3 m・台の高さ 1.2 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 左にはしご、上に台と手すり、右へ黄色い滑る板。左右と前後で形が違うので向きが分かる。0 コマ目は横(滑る板が右へ下りる)から。
import math

from palette import PALETTE as P

import _parts as pt

TOP = 1.2  # 台の高さ


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    parts = [b("deck", (0.5, 0.5, 0.06), (-0.55, 0, TOP), P["can_red"], 0.01, 0.018)]
    for sx in (-0.78, -0.32):  # 台の脚 4 本
        for sy in (-0.22, 0.22):
            parts.append(b(f"leg{sx}{sy}", (0.06, 0.06, TOP), (sx, sy, TOP / 2), P["teal"], 0.006, 0.014))
    for sy in (-0.22, 0.22):  # はしごの横の棒(左へ傾く)と手すり
        parts.append(b(f"rail{sy}", (0.05, 0.05, 1.45), (-1.0, sy, 0.66), P["teal"], 0.006, 0.014, rot=(0, 20, 0)))
        parts.append(b(f"guard{sy}", (0.5, 0.04, 0.04), (-0.55, sy, TOP + 0.32), P["teal"], 0.006, 0.012))
        parts.append(b(f"guard_post{sy}", (0.04, 0.04, 0.32), (-0.32, sy, TOP + 0.16), P["teal"], 0.006, 0.012))
    for i in range(4):  # はしごの段
        z = 0.2 + i * 0.27
        parts.append(b(f"rung{i}", (0.04, 0.44, 0.04), (-1.0 + (z - 0.66) * math.tan(math.radians(20)), 0, z), P["metal"], 0.006, 0.01))
    # 滑る板: 台の右の端から地面へ
    x0, x1 = -0.3, 1.1
    ang = math.degrees(math.atan2(TOP, x1 - x0))
    length = math.hypot(x1 - x0, TOP)
    parts.append(b("chute", (length, 0.44, 0.04), ((x0 + x1) / 2, 0, TOP / 2 + 0.03), P["plate"], 0.008, 0.018, rot=(0, ang, 0)))
    for sy in (-0.23, 0.23):
        parts.append(b(f"chute_side{sy}", (length, 0.03, 0.1), ((x0 + x1) / 2, sy, TOP / 2 + 0.08), P["plate"], 0.006, 0.012,
                       rot=(0, ang, 0)))
    parts.append(b("foot", (0.3, 0.44, 0.04), (1.22, 0, 0.03), P["plate"], 0.006, 0.014))
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((464, 288), (0.0, 0.75))
