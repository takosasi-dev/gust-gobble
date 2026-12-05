# ペットボトル(高さ約 0.25 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 円筒だと 8 方向が同じ絵になるので、胴の前だけの青いラベルと黄色い帯で向きが分かる形にする。0 コマ目はラベルがこちらを向く。
from palette import PALETTE as P


def build(kit):
    s = kit.shape
    parts = [
        s("cyl", "body", (0.035, 0.17), (0, 0, 0.095), P["bottle_clear"]),
        s("cyl", "foot", (0.033, 0.012), (0, 0, 0.006), P["bottle_cap"]),
        s("ball", "shoulder", (0.034, 0.034, 0.045), (0, 0, 0.18), P["bottle_clear"]),
        s("cyl", "neck", (0.016, 0.03), (0, 0, 0.225), P["bottle_clear"]),
        s("cyl", "cap", (0.02, 0.022), (0, 0, 0.245), P["bottle_cap"]),
        s("box", "label", (0.05, 0.012, 0.07), (0, -0.034, 0.1), P["bottle_cap"]),
        s("box", "stripe", (0.032, 0.013, 0.014), (0, -0.036, 0.1), P["plate"]),
    ]
    for o in parts:
        o.modifiers["outline"].thickness = 0.012
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (40, 56),
        "center_m": (0.0, 0.125),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
