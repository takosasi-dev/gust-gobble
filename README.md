# GustGobble(仮称)

> **開発の状況: Phase 0、まだ遊べない、名前は仮称。**
> いまあるのは、Godot のプロジェクト・Windows の exe の書き出し・テスト・Blender で 8 方向から撮ったゴミ箱をシートにして Godot で回す通り道と、竜巻の体の試し描きだけです。

![Blender の台本で描いたゴミ箱を、縦軸で 45° ずつ回して 8 方向から撮ったシート](docs/phase0-trash_can.png)

![竜巻の体の試し描き。行は大きさ 1・2・3 m で時刻を 1/6 秒ずつ進めた物、最後の行は時刻を止めて大きさだけを 1.0〜3.0 m に変えた物。周りをゴミ箱が回る](docs/phase0-funnel.png)

小さなつむじ風を動かし、物を巻き込むほど大きくなって、最後はビルまで飲み込む横視点のゲーム。Windows 用。物の絵は Blender の台本で作り、竜巻の体は Godot で描きます。

## 動かすのに要る物

| 物 | 版 |
|---|---|
| Godot | 4.7.2(Windows の書き出しテンプレートも) |
| Blender | 4.2 LTS(絵を作り直す時だけ) |
| Python | 3.11 以上と Pillow(絵をシートにまとめる時・確認画像を作る時だけ) |

Godot と Blender の場所は環境変数 `GODOT`・`BLENDER` で渡します(無ければ PATH の `godot`・`blender`)。どのコマンドも窓を出しません。

```
python tools/gd.py import     # 最初に 1 回(取り込み)
python tools/gd.py test       # テスト
python tools/gd.py export     # build/GustGobble.exe を作る
python tools/gd.py smoke      # 書き出した exe を窓なしで 1 秒動かし、終了コード 0 を確かめる
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gd.py funnel     # 竜巻の体の形を書き出し、Pillow で塗って docs/phase0-funnel.png にする
```

`docs/phase0-funnel.png` は、Godot の画面と同じ形(ui/funnel.gd の `ops()`)を Pillow で塗り直した物です。縁のなめらかさは実際の画面と違います。実際の画面は `build/GustGobble.exe` を開くと見られます。

## 作り

```
core/        画面に依存しないロジック(乱数・調整値・文言)
ui/          画面。シートの読み込み(sprites.gd)、足元で立たせる絵(actor.gd)、竜巻の体(funnel.gd)
art_src/     Blender の台本(物ごと)と色の表(palette.py)
tools/art/   render.py(Blender で描き出す)・pack.py(シートと表にまとめる)・funnel_preview.py(竜巻の確認画像)
assets/sprites/  シートの PNG とコマの表の JSON
tests/       自前のテストランナー(python tools/gd.py test)
```

物の絵は「台本で形を組む → 縦軸で 45° ずつ回して背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさ(1 m = 160 px)で描き、画面では半分(1 m = 80 px)に縮めて出します。

竜巻の体は大きさが連続で変わるので、連番の絵にせず、半透明の体と回る帯を多角形で重ねて Godot で描きます。

## ライセンス

MIT(LICENSE)。
