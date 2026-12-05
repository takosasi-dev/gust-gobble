# 古タイヤ(立てた直径 0.55 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 正面は丸、横からは細い板に見える。片側にだけ銀のホイールと黄色い印を付けて、表と裏が分かる。0 コマ目はホイールの側がこちらを向く。
from palette import PALETTE as P

import _parts as pt


def build(kit):
    parts = [
        pt.frustum(kit, "tread", 0.275, 0.275, 0.2, (0, 0, 0.275), P["wheel"], 0.02, rot=(90, 0, 0)),
        pt.frustum(kit, "rim", 0.15, 0.15, 0.03, (0, -0.095, 0.275), P["metal"], 0.01, rot=(90, 0, 0)),
        pt.frustum(kit, "hub", 0.05, 0.05, 0.03, (0, -0.115, 0.275), P["frame"], 0.008, rot=(90, 0, 0)),
        pt.box(kit, "mark", (0.05, 0.012, 0.05), (0.2, -0.1, 0.36), P["plate"], 0.005, 0),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return pt.spin((112, 112), (0.0, 0.28))
