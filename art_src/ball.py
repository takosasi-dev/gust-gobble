# サッカーボール風の球(直径 0.22 m)の形と、8 方向から撮る回転(spin の 8 コマ)。render.py が build(kit) を呼ぶ。
# 白い球に黒い五角のつぎはぎを正二十面体の頂点の向きに 12 枚貼り、傾けて置く。真ん丸の単色だと 8 方向が同じなので、模様のずれで回りが分かる。
import math

from palette import PALETTE as P

R = 0.11


def _dirs():
    phi = (1 + 5 ** 0.5) / 2
    vs = [(0, a, b * phi) for a in (-1, 1) for b in (-1, 1)]
    vs += [(a, b * phi, 0) for a in (-1, 1) for b in (-1, 1)]
    vs += [(a * phi, 0, b) for a in (-1, 1) for b in (-1, 1)]
    out = []
    ax, az = math.radians(31), math.radians(23)  # 傾け(どの向きにも同じ絵にならないように)
    for x, y, z in vs:
        n = math.sqrt(x * x + y * y + z * z)
        x, y, z = x / n, y / n, z / n
        y, z = y * math.cos(ax) - z * math.sin(ax), y * math.sin(ax) + z * math.cos(ax)
        x, y = x * math.cos(az) - y * math.sin(az), x * math.sin(az) + y * math.cos(az)
        out.append((x, y, z))
    return out


def build(kit):
    s = kit.shape
    base = s("ball", "ball", (R, R, R), (0, 0, R), P["white"])
    base.modifiers["outline"].thickness = 0.014
    parts = [base]
    for i, (x, y, z) in enumerate(_dirs()):
        a = -math.asin(y)  # 面の向き(局所 z)を球の外向きに合わせる
        b = math.atan2(x, z)
        p = s("ball", f"patch{i}", (0.04, 0.04, 0.012), (x * (R - 0.003), y * (R - 0.003), R + z * (R - 0.003)),
              P["wheel"], line=None, rot=(math.degrees(a), math.degrees(b), 0))
        parts.append(p)
    kit.turntable(parts, start=1, dirs=8)
    return {
        "size_px": (48, 48),
        "center_m": (0.0, 0.11),
        "pivot_m": (0.0, 0.0),
        "animations": {
            "spin": {"start": 1, "end": 8, "step": 1, "loop": True, "fps": 8},
        },
    }
