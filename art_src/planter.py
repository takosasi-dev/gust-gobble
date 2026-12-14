# 木の植え込みの箱(幅 0.8 m、植木込みで高さ約 0.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 細長い箱なので横向きで幅が変わる。植木の玉を左右で大きさを変えて置き、前に札を付ける。0 コマ目は札がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.box(kit, "box", (0.8, 0.34, 0.32), (0, 0, 0.16), P["wood"], 0.012, 0.02),
        pt.box(kit, "rim", (0.84, 0.38, 0.04), (0, 0, 0.33), P["wood_dark"], 0.008, 0.016),
        pt.box(kit, "soil", (0.74, 0.28, 0.02), (0, 0, 0.345), P["soil"], 0.004, 0),
        pt.box(kit, "plate", (0.2, 0.012, 0.08), (0, -0.176, 0.17), P["panel"], 0.004, 0.008),
        kit.shape("ball", "bush0", (0.2, 0.15, 0.17), (-0.22, 0, 0.45), P["leaf"]),
        kit.shape("ball", "bush1", (0.15, 0.12, 0.13), (0.06, 0.02, 0.42), P["leaf_dark"]),
        kit.shape("ball", "bush2", (0.12, 0.1, 0.1), (0.27, -0.02, 0.4), P["leaf"]),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((160, 128), (0.0, 0.34))
