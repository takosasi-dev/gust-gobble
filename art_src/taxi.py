# 都心のタクシー(長さ 4.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 黄色い車体に、屋根の白い行灯と横の黒白の帯。前に明かり、後ろに赤い灯。0 コマ目は前が右。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    b = lambda *a, **k: pt.box(kit, *a, **k)
    lw = 0.045
    parts = [
        b("body", (4.6, 1.75, 0.7), (0, 0, 0.62), P["taxi"], 0.08, lw),
        b("cabin", (2.3, 1.6, 0.6), (-0.2, 0, 1.24), P["taxi"], 0.1, lw),
        b("win_l", (2.0, 0.02, 0.4), (-0.2, -0.81, 1.26), P["glass"], 0.02, 0.0),
        b("win_r", (2.0, 0.02, 0.4), (-0.2, 0.81, 1.26), P["glass"], 0.02, 0.0),
        b("shield", (0.02, 1.4, 0.42), (0.96, 0, 1.24), P["glass"], 0.02, 0.0),
        b("lamp_top", (0.5, 0.3, 0.2), (0.1, 0, 1.65), P["white"], 0.03, 0.025),
        b("bumper_f", (0.1, 1.7, 0.16), (2.32, 0, 0.4), P["metal"], 0.02, 0.02),
        b("bumper_r", (0.1, 1.7, 0.16), (-2.32, 0, 0.4), P["metal"], 0.02, 0.02),
    ]
    for y in (-0.885, 0.885):
        for i in range(8):
            parts.append(b(f"check{y}{i}", (0.25, 0.02, 0.1), (-1.6 + i * 0.46, y, 0.72), P["line"] if i % 2 else P["white"], 0.004, 0.0))
    for y in (-0.6, 0.6):
        parts.append(b(f"lamp{y}", (0.04, 0.32, 0.14), (2.31, y, 0.72), P["lamp"], 0.01, 0.0))
        parts.append(b(f"tail{y}", (0.04, 0.32, 0.14), (-2.31, y, 0.76), P["can_red"], 0.01, 0.0))
    for x in (-1.45, 1.45):
        for y in (-0.78, 0.78):
            parts += pt.wheel(kit, f"w{x}{y}", 0.36, 0.26, (x, y, 0.36), P["wheel"], P["metal"], 0.03)
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((416, 160), (0.0, 0.86), 80)
