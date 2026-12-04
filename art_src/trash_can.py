# ゴミ箱(車輪つきの角形、高さ 0.6 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 円筒だと 8 方向が同じ絵になるので、前の札・後ろの取っ手と車輪・前の足で向きが分かる形にする。0 コマ目は前(札)がこちらを向く。
from palette import PALETTE as P


def build(kit):
    s = kit.shape
    parts = [
        s("box", "body", (0.44, 0.48, 0.5), (0, 0, 0.33), P["bin"]),
        s("box", "lid", (0.48, 0.54, 0.06), (0, -0.02, 0.61), P["bin_lid"]),
        s("cyl", "handle", (0.025, 0.36), (0, 0.29, 0.6), P["wheel"], rot=(0, 90, 0)),
        s("cyl", "wheel_l", (0.075, 0.05), (-0.2, 0.2, 0.075), P["wheel"], rot=(0, 90, 0)),
        s("cyl", "wheel_r", (0.075, 0.05), (0.2, 0.2, 0.075), P["wheel"], rot=(0, 90, 0)),
        s("box", "foot", (0.3, 0.08, 0.08), (0, -0.18, 0.04), P["wheel"]),
        s("box", "plate", (0.2, 0.03, 0.16), (0, -0.25, 0.38), P["plate"]),
    ]
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (160, 160),
        "center_m": (0.0, 0.36),  # 画の中心。足元(0, 0)は下から 22 px
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},  # 1 秒で 1 周(見せ方の速さは ui が決める)
        },
    }
