# 調整値。数値はここだけに置く(INV-6)。§9.9 の値は Phase 1 で入れ、測って決めて §8.2 に書く。
# Phase 0 では刻み・1 フレームの上限・smoke の長さと、竜巻の体の試し描き(D-5、R-3)の見た目の値だけを持つ。どれも根拠の無い目安。
# 写し元: knock-chain の core/balance.gd(コミット 242bcba)。
extends RefCounted

const TICK_HZ := 120
const MAX_STEPS_PER_FRAME := 8
const SMOKE_SECONDS := 1.0  # --smoke で画面を出してから終わるまで(仕様書 §9.10)

# 画面の縮尺: 1 m = 80 px(tools/art/render.py の PX_PER_M 160 の半分。2 倍で描いて半分で出す)
const SCREEN_PX_PER_M := 80.0
const PROP_DIRS := 8  # 物を撮った向きの数

# 竜巻の体(ui/funnel.gd)。長さは「竜巻の大きさ(m)× 1 m の px」に掛ける倍率
const FUNNEL_HEIGHT := 2.2  # 高さ
const FUNNEL_R_BOTTOM := 0.1  # 足元の半径
const FUNNEL_R_TOP := 0.75  # てっぺんの半径
const FUNNEL_FLARE := 1.6  # 上ほど開く度合い(半径 = 足元 + (てっぺん - 足元) × 高さの割合 ^ これ)
const FUNNEL_TILT := 0.22  # 少し上から見た傾き(輪を楕円にする 縦 / 横)
const FUNNEL_SWAY := 0.12  # 体のくねり(てっぺんの横ずれ)
const FUNNEL_SWAY_HZ := 0.35  # くねりの速さ(往復 / 秒)
const FUNNEL_SEGMENTS := 20  # 体の縁を何段に分けるか
const FUNNEL_BODY_LAYERS := [[1.0, 0.13], [0.7, 0.15], [0.4, 0.2]]  # 体を重ねる [半径の倍率, 不透明度]
const FUNNEL_CAP_ALPHA := 0.13  # てっぺんの口(楕円)の不透明度
const FUNNEL_BANDS := 14  # 回る帯の数
const FUNNEL_BAND_ARC := 2.8  # 帯 1 本の長さ(rad)
const FUNNEL_BAND_SLOPE := 0.05  # 帯が 1 rad 進む間に上がる高さの割合(螺旋)
const FUNNEL_BAND_W := 0.1  # 帯の太さ(てっぺんで)
const FUNNEL_BAND_W_FOOT := 0.35  # 足元での帯の太さ(てっぺんに対する割合)
const FUNNEL_BAND_TIP := 0.3  # 帯の両端の太さ(真ん中に対する割合。0 にすると四角がつぶれて塗れない)
const FUNNEL_BAND_POINTS := 10  # 帯 1 本を何点で結ぶか
const FUNNEL_SPIN := 5.0  # 帯の回る速さ(rad / 秒)
const FUNNEL_DUST_R := 0.55  # 足元の土ぼこりの半径
const FUNNEL_DUST_ALPHA := 0.45

# 巻き込んだ物の回り方(Phase 0 はゴミ箱だけ)
const ORBIT_SPIN := 3.0  # 体の周りを回る速さ(rad / 秒)
const ORBIT_R := 0.85  # 回る半径(体の半径に掛ける)
const ORBIT_SELF_SPIN := 2.0  # 物そのものが向きを変える速さ(回る角度に掛ける)

# Phase 0 の見せ方(ui/main.gd)
const DEMO_SIZE_MIN := 1.0
const DEMO_SIZE_MAX := 3.0
const DEMO_SIZE_PERIOD := 8.0  # 大きさが 1 往復する秒
const DEMO_ORBIT := [[0.35, 0.0], [0.6, 2.1], [0.85, 4.2]]  # 回るゴミ箱 [高さの割合, 角度のずれ]
