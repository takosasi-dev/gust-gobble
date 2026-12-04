# tools/shoot_funnel.gd が書き出した竜巻の体の形(多角形と回るゴミ箱)を Pillow で塗り、1 枚の確認画像にする。
# 窓を出せないための代わり。形・重なり順・色は Godot の画面と同じ ops() から来るが、縁のなめらかさは実際の画面と違う。
# 使い方: python tools/art/funnel_preview.py <funnel_ops.json> <出力.png>(行 = 大きさ、列 = 時刻。最後の行は大きさだけを変える)
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art_src"))
from palette import PALETTE  # noqa: E402

CELL = (460, 620)  # 1 コマの大きさ(画面の px)
GROUND_Y = 570  # コマの中の地面の高さ


def rgb(key):
    h = PALETTE[key].lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if len(sys.argv) != 3:
        print("使い方: python tools/art/funnel_preview.py <funnel_ops.json> <出力.png>")
        return 2
    doc = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    sheet_doc = json.loads((ROOT / "assets/sprites/trash_can.json").read_text(encoding="utf-8"))
    sheet = Image.open(ROOT / "assets/sprites/trash_can.png").convert("RGBA")
    scale = sheet_doc["scale"]
    frames = sheet_doc["animations"]["spin"]["frames"]
    sprites = [sheet.crop((f["x"], f["y"], f["x"] + f["w"], f["y"] + f["h"]))
               .resize((round(f["w"] * scale), round(f["h"] * scale)), Image.LANCZOS) for f in frames]

    shots = doc["shots"]
    rows = max(s["row"] for s in shots) + 1
    cols = max(sum(1 for s in shots if s["row"] == r) for r in range(rows))
    out = Image.new("RGB", (cols * CELL[0], rows * CELL[1]), rgb("sky"))
    col_of = {}
    for s in shots:
        c = col_of.get(s["row"], 0)
        col_of[s["row"]] = c + 1
        cell = Image.new("RGB", CELL, rgb("sky"))  # RGB の下地でないと Draw の "RGBA" が混ぜずに置き換える
        d = ImageDraw.Draw(cell, "RGBA")
        d.rectangle([0, GROUND_Y, CELL[0], CELL[1]], fill=rgb("ground"))
        ox, oy = CELL[0] / 2, GROUND_Y
        for op in s["ops"]:
            if "poly" in op:
                d.polygon([(x + ox, y + oy) for x, y in op["poly"]], fill=tuple(round(v * 255) for v in op["color"]))
            else:
                f = frames[op["frame"]]
                sp = sprites[op["frame"]]
                x = round(op["pos"][0] + ox - f["pivot"][0] * scale)
                y = round(op["pos"][1] + oy - f["pivot"][1] * scale)
                cell.paste(sp, (x, y), sp)
        d.text((8, 6), f"size {s['size']:.1f} m   t {s['t']:.2f} s", fill=(255, 255, 255))
        d.line([(CELL[0] - 1, 0), (CELL[0] - 1, CELL[1])], fill=(0, 0, 0))
        d.line([(0, CELL[1] - 1), (CELL[0], CELL[1] - 1)], fill=(0, 0, 0))
        out.paste(cell, (c * CELL[0], s["row"] * CELL[1]))
    Path(sys.argv[2]).parent.mkdir(parents=True, exist_ok=True)
    out.save(sys.argv[2], optimize=True)
    print(f"PREVIEW_OK {sys.argv[2]} {out.size[0]}x{out.size[1]} {len(shots)} コマ")
    return 0


if __name__ == "__main__":
    sys.exit(main())
