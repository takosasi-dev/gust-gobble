# GustGobble(仮称)

> **開発の状況: Phase 1(遊びの芯)、名前は仮称。**
> 最初の面 1-1 だけを遊べます。竜巻を左右に動かして小物を吸い込み、大きくなって、さっき弾かれた物を飲み込めます。制限時間・評価・建物・邪魔物・画面一式はまだありません(Phase 2 以降)。

![Blender の台本で描いた小物 10 種を、縦軸で 45° ずつ回して 8 方向から撮ったシート。上から空き缶・ボール・ペットボトル・植木鉢・バケツ・段ボール箱・ゴミ箱・三角コーン・ベンチ・自動販売機](docs/phase1-props.png)

![竜巻の体の試し描き。行は大きさ 1・2・3 m で時刻を 1/6 秒ずつ進めた物、最後の行は時刻を止めて大きさだけを 1.0〜3.0 m に変えた物。周りをゴミ箱が回る](docs/phase0-funnel.png)

小さなつむじ風を動かし、物を巻き込むほど大きくなって、最後はビルまで飲み込む横視点のゲーム。Windows 用。物の絵は Blender の台本で作り、竜巻の体は Godot で描きます。

## 操作

| 動作 | キーボード | ゲームパッド |
|---|---|---|
| 左右に動く | A / D | 左スティック・十字キー |
| 強く吸う(押している間。吸う範囲が広がり、動きが遅くなる) | J | RT |

- 飲めるのは「竜巻の大きさの半分」までの大きさの物です。大きすぎる物に当たると弾かれ、巻き込んだ重さを少し失って、何個かが周りに散らばります(拾い直せます)。
- 起動引数: `--shake=0|half|full`(画面の揺れ)・`--no-flash`(弾いた物を白く光らせない)。設定の画面は Phase 3 で作ります。

## 動かすのに要る物

| 物 | 版 |
|---|---|
| Godot | 4.7.2(Windows の書き出しテンプレートも) |
| Blender | 4.2 LTS(絵を作り直す時だけ) |
| Python | 3.11 以上と Pillow(絵をシートにまとめる時・確認画像を作る時だけ。効果音を作り直すのは標準ライブラリだけ) |

Godot と Blender の場所は環境変数 `GODOT`・`BLENDER` で渡します(無ければ PATH の `godot`・`blender`)。どのコマンドも窓を出しません。

```
python tools/gd.py import     # 最初に 1 回(取り込み)
python tools/gd.py test       # テスト
python tools/gd.py export     # build/GustGobble.exe を作る
python tools/gd.py smoke      # 書き出した exe を窓なしで起動し、1-1 を記録のとおり自動で遊ぶ(SMOKE_OK と終了コード 0)
python tools/gd.py art        # Blender で描き出し(art_out/)、シートにまとめる(assets/sprites/)
python tools/gd.py funnel     # 竜巻の体の形を書き出し、Pillow で塗って docs/phase0-funnel.png にする
python tools/gd.py run res://tests/stress.gd           # 物 3000 個を bot に 120 秒動かさせ、step と snapshot の時間を出す
python tools/gd.py run res://tools/record_replay.gd    # bot に 1-1 を遊ばせ、記録 data/replays/1-1.json を作り直す
python tools/gen_sfx.py       # 仮の効果音を assets/sfx/ に作り直す(何度回しても同じバイト列)
```

`docs/phase0-funnel.png` は、Godot の画面と同じ形(ui/funnel.gd の `ops()`)を Pillow で塗り直した物です。縁のなめらかさは実際の画面と違います。

## 作り

```
core/        画面に依存しないロジック。world(1 面と step)・twister(竜巻の動き)・gobble(吸う・巻き込む・弾かれる、判定はここだけ)・
             props(物の状態と空間の格子)・stage_store(面と物の表の読み込みと検査)・replay(入力の記録)・rng・balance(数値)・strings(文言)
data/        props.json(物の種類)・stages/(面)・replays/(入力の記録)
ui/          stage_view(面の画面)・funnel(竜巻の体)・orbit(回る物の置き方)・camera(引き)・fx(揺れと光)・sprites・kit(色)
audio/       効果音の再生
art_src/     Blender の台本(物ごと)と色の表(palette.py)
tools/       gd.py(入口)・art/(描き出しとシート)・gen_sfx.py・record_replay.gd・api_probe.gd
tests/       自前のテストランナー・bot・stress
```

core は 1 tick = 1/120 秒で進み、同じ面・同じ入力なら毎回同じ結果になります。画面は core の snapshot を描くだけです。

物の絵は「台本で形を組む → 縦軸で 45° ずつ回して背景透過の連番を描き出す → 1 枚のシートとコマの表(足元の点)にまとめる → Godot が起動時に読む」の流れです。2 倍の大きさ(1 m = 160 px)で描き、画面では半分(1 m = 80 px)に縮めて出します。竜巻の体は大きさが連続で変わるので、連番の絵にせず、半透明の体と回る帯を多角形で重ねて Godot で描きます。

## ライセンス

MIT(LICENSE)。
