# 空き缶(立てた、高さ約 0.16 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 円筒だと 8 方向が同じ絵になるので、胴の前だけの白い札と、上面の端に寄せた飲み口のタブで向きが分かる形にする。0 コマ目は札がこちらを向く。
from palette import PALETTE as P


def build(kit):
    s = kit.shape
    parts = [
        s("cyl", "body", (0.05, 0.13), (0, 0, 0.075), P["can_red"]),
        s("cyl", "base", (0.047, 0.012), (0, 0, 0.006), P["metal"]),
        s("cyl", "top", (0.047, 0.012), (0, 0, 0.146), P["metal"]),
        s("box", "label", (0.055, 0.012, 0.06), (0, -0.049, 0.075), P["white"]),
        s("box", "tab", (0.04, 0.014, 0.008), (0.012, 0, 0.156), P["metal"]),
    ]
    for o in parts:
        o.modifiers["outline"].thickness = 0.012  # 小さい物なので輪郭を細くする
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (40, 40),
        "center_m": (0.0, 0.08),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
