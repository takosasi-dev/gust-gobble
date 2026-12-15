# 調整値。数値はここだけに置く(INV-6)。§9.9 の値は根拠の無い初期値のまま入れ、Phase 1 で測って §8.2 に書く。
# 「仕様書に無い値」の印を付けた物は Phase 1 で足した(動きの速さ・押し戻し・散らばり方・カメラ・演出など)。
# 写し元: knock-chain の core/balance.gd(コミット 242bcba)。
extends RefCounted

const TICK_HZ := 120
const MAX_STEPS_PER_FRAME := 8

# 縮尺: 1 m = 80 px(tools/art/render.py の PX_PER_M 160 の半分。2 倍で描いて半分で出す)。core の位置も px(カメラの寄りが 1 の時の画面の px)
const SCREEN_PX_PER_M := 80.0
const SCREEN_W := 1280.0
const SCREEN_H := 720.0
const PROP_DIRS := 8  # 物を撮った向きの数

# ---------- §9.9 の調整値(初期値) ----------
const ABSORB_RATIO := 0.5  # D-1
const SIZE_BASE := 1.0  # D-2(m)
const SIZE_EXP := 0.4
const BUMP_LOSS := 0.03  # D-3: 弾かれた時に失う重さの割合
const BUMP_COOLDOWN := 30  # 同じ物で続けて弾かれない tick
const ORBIT_MAX := 80  # D-4: ui が回して見せる数の上限。core が持つ「最新の巻き込み」もこの数まで
const SUCK_RADIUS_MUL := 1.6  # 吸う範囲の半径 = 大きさ(m)× これ
const SUCK_STRONG_MUL := 1.5  # 強く吸う間、範囲と吸い寄せる速さに掛ける
const SUCK_SLOW := 0.6  # 強く吸う間、最高速に掛ける
const PULL_SPIN := 6.0  # 吸われている物の角速度(rad / 秒)
const PULL_RATE := 0.9  # 吸われている物の半径の縮み(大きさを 1 とした割合 / 秒)
const CORE_RADIUS := 0.2  # 半径がこれ(大きさを 1 とした割合)未満で巻き込む
const SPEED_BY_SIZE := 0.15  # 最高速 = SPEED_BASE × (1 + これ × (大きさ − SIZE_BASE))
const CELL_PX := 256  # 空間の格子の帯の幅(px)
const MILESTONES := [2, 5, 10, 20, 50, 100]  # 大きく出す区切り(m)
const BREAK_WARN_TICKS := 48  # FR-7: 建物が割れる前に揺れる長さ(予兆。これより早く割れない)
const WATER_DRAIN := 2.0  # FR-9: 放水に当たっている間、毎秒失う重さ
const SPIT_COOLDOWN := 60  # FR-8: 吐いてから次に吐けるまで(tick)
const SPIT_IGNORE_TICKS := 90  # §10: 吐いた物をこの間は吸わない
const S_MUL := 2.0  # §9.8: 目標のこの倍以上で S
const A_MUL := 1.4  # 目標のこの倍以上で A

# ---------- 仕様書に無い値(Phase 2 で足した。どれも目安) ----------
const TIME_LOW_SECONDS := 10  # FR-12: 残りがこの秒で表示を変える(time_low)
const HITSTOP_BREAK := 8  # 建物が割れた時に core を止める tick
const BREAK_FLY_TICKS := 50  # 割れた部品が地面に着くまで
const BREAK_SPREAD := 1.6  # 部品が散る幅 = 建物の幅 × これ
const BREAK_FROM_DROP := 0.6  # 部品が出る高さの差(端の部品ほど低い所から。建物の高さに掛ける)
const BREAK_ARC := 0.3  # 部品が飛ぶ弧の高さ(建物の高さに掛ける)
const BUILDING_H := 0.9  # 建物の高さ = 大きさ(m)× これ(部品が出る高さと、図形の高さ)
const SPIT_DIST := 3.5  # 吐いた物が飛ぶ距離 = 大きさ(m)× これ(SCATTER_DIST_MAX_PX で止める)
const SPIT_TICKS := 40  # 吐いた物が地面に着くまで
const SPIT_ARC := 0.5  # 吐いた物の弧の高さ = 大きさ(m)× これ
const TRUCK_HALF_PX := 120.0  # 放水車の半幅
const WATER_REACH_PX := 640.0  # 放水車の前の端から、水が届く長さ
const WALL_HALF_PX := 16.0  # 防風壁の半幅(大きさに関係なく通れない、FR-10)
const WALL_H_PX := 320.0  # 防風壁の高さ(図形)
const FAN_HALF_PX := 60.0  # 大型扇風機の半幅
const FAN_REACH_PX := 960.0  # 扇風機の前の端から、風が届く長さ
const FAN_SPEED := 200.0  # 風が竜巻を押す速さ(px / 秒。動く速さとは別に足す)

# ---------- 仕様書に無い値(Phase 1 で足した。どれも目安) ----------
const SPEED_BASE := 360.0  # 大きさ 1 の最高速(px / 秒)
const ACCEL := 1800.0  # 入力の向きへの加速(px / 秒²)
const FRICTION := 1400.0  # 入力が無い時の減速(px / 秒²)
const TWISTER_HALF_W := 0.3  # 竜巻の縁(足元の半幅)= 大きさ(m)× これ。飲めない物との重なりを見る
const BUMP_PUSH := 420.0  # 弾かれた時に押し戻す速さ(px / 秒)
const HITSTOP_BUMP := 6  # 弾かれた時に core を止める tick(共通 §4)
const PULL_RISE := 0.9  # 吸われた物が巻き込まれるまでに上がる高さ = 大きさ(m)× これ
const SCATTER_MAX := 6  # 1 回で散らばる物の数の上限
const SCATTER_DIST := [1.9, 2.8]  # 散らばる距離 = 大きさ(m)× この間の値(§10 の上限は下の px)
const SCATTER_DIST_MAX_PX := 1600.0
const SCATTER_TICKS := 60  # 散らばった物が地面に着くまで
const SCATTER_ARC := 1.2  # 散らばる時の弧の高さ = 大きさ(m)× これ
const SCATTER_FROM := 0.8  # 散らばる物が出る高さ = 大きさ(m)× これ
const SCATTER_SPIN := 0.15  # 散らばって飛ぶ物の回る速さ(rad / tick。snapshot の angle)
const STAGE_PROPS_MAX := 3000  # §10: 面の物がこれを超えたら読み込まない
const NEAR_HALF_W_PX := 1600.0  # snapshot の props_near の既定の半幅(ui は見えている半幅を渡す)

# ---------- 画面(ui) ----------
const GROUND_SCREEN_Y := 640.0  # 地面を置く画面の高さ(FR-15: 常に下の方)
const CAM_REF_SIZE := 1.4  # この大きさまでは寄りのまま
const CAM_EXP := 0.8  # 寄り = (CAM_REF_SIZE / 大きさ) ^ これ。1 未満なので、竜巻は画面の上でも少しずつ大きく見える
const CAM_ZOOM_MIN := 0.06  # 引きの上限
const CAM_FOLLOW := 6.0  # カメラが追う速さ(1 / 秒)
const CAM_LEAD := 0.3  # 竜巻を画面の真ん中から横の半分のこの割合より外へ出さない
const GROUND_STRIPE_PX := 160.0  # 動きが分かるように地面に引く縞の間
const NEAR_MARGIN_PX := 160.0  # 画面の端の外も少し描く
# Phase 2 の画面(形だけの図形。絵は Phase 5)
const WARN_SHAKE_PX := 5.0  # 揺れている建物の横ずれ(割れる直前ほど大きい)
const WARN_SHAKE_HZ := 18.0
const TRUCK_H_PX := 110.0  # 放水車の高さ
const WATER_FROM := 0.75  # 水が出る高さ(放水車の高さに掛ける)
const WATER_ALPHA := 0.45
const FAN_H_PX := 200.0  # 扇風機の羽の中心の高さ
const FAN_SPIN := 9.0  # 羽の回る速さ(rad / 秒)
const WIND_LINES := 5  # 風の筋の数
const WIND_LINE_SPEED := 600.0  # 風の筋が流れる速さ(px / 秒)
const TIME_LOW_SCALE := 1.4  # 残り 10 秒の数字の大きさ
const RESULT_WAIT_MS := 800  # 結果の画面で、入力を受け付けるまで(時間切れの瞬間に押していたキーで飛ばさない)
const RESULT_ROWS_MAX := 10  # 結果の画面に並べる種類の数

# 竜巻の体(ui/funnel.gd)。長さは「竜巻の大きさ(m)× 1 m の px」に掛ける倍率
const FUNNEL_HEIGHT := 2.2  # 高さ
const FUNNEL_R_BOTTOM := 0.1  # 足元の半径
const FUNNEL_R_TOP := 0.75  # てっぺんの半径
const FUNNEL_FLARE := 1.6  # 上ほど開く度合い(半径 = 足元 + (てっぺん - 足元) × 高さの割合 ^ これ)
const FUNNEL_TILT := 0.22  # 少し上から見た傾き(輪を楕円にする 縦 / 横)
const FUNNEL_SWAY := 0.12  # 体のくねり(てっぺんの横ずれ)
const FUNNEL_SWAY_HZ := 0.35  # くねりの速さ(往復 / 秒)
const FUNNEL_SEGMENTS := 20  # 体の縁を何段に分けるか
const FUNNEL_TOP_SEGMENTS := 48  # てっぺんの雲と口の楕円の角の数(大きいと 20 角では縁が角ばって見えた。0.5.1)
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
# Phase 5 の作り込み(仕様書に無い値。どれも目安)
const FUNNEL_FOOT_TINT := 0.35  # 体の足元を地面の色へ寄せる割合(巻き上げた土)
const FUNNEL_HEAD_TINT := 0.35  # 体の上を暗い雲の色へ寄せる割合
const FUNNEL_CLOUD_R := 1.25  # てっぺんの雲の半径(てっぺんの半径に掛ける)
const FUNNEL_CLOUD_ALPHA := 0.3
const FUNNEL_DEBRIS := 12  # 体の周りを上がる飾りの粒の数(回る物とは別。増えない)
const FUNNEL_DEBRIS_SIZE := 0.035  # 粒の大きさ(大きさ(m)× 1 m の px に掛ける)
const FUNNEL_DEBRIS_RISE := 0.25  # 粒が上がる速さ(体の高さの割合 / 秒)
const FUNNEL_DEBRIS_ALPHA := 0.75
const FUNNEL_PUFFS := 6  # 足元の土煙の数
const FUNNEL_PUFF_RATE := 0.8  # 土煙が広がって消える速さ(回 / 秒)
const FUNNEL_PUFF_R := 0.18  # 土煙の半径(大きさ(m)× 1 m の px に掛ける)
const FUNNEL_PUFF_ALPHA := 0.35
const FUNNEL_STRONG_SPIN := 1.8  # 強く吸う間、帯と粒が回る速さに掛ける
const FUNNEL_STRONG_BAND_W := 1.35  # 強く吸う間、帯の太さに掛ける

# 巻き込んだ物の回り方(ui/orbit.gd)
const ORBIT_SPIN := 3.0  # 体の周りを回る速さ(rad / 秒)
const ORBIT_R := 0.85  # 回る半径(体の半径に掛ける)
const ORBIT_SELF_SPIN := 2.0  # 物そのものが向きを変える速さ(回る角度に掛ける)
const ORBIT_U := [0.12, 0.92]  # 回る高さの割合の範囲
const DEMO_ORBIT := [[0.35, 0.0, "trash_can"], [0.6, 2.1, "trash_can"], [0.85, 4.2, "trash_can"]]  # 確認画像(tools/shoot_funnel.gd)の回る物

# 手応え(ui/fx.gd、共通 §4)
const SHAKE_LEVELS := {"0": 0.0, "half": 0.5, "full": 1.0}  # 設定の「画面の揺れ」(なし・半分・普通)
const SHAKE_BUMP := 7.0  # 弾かれた時の揺れ(px)
const SHAKE_MILESTONE := 12.0  # 区切りの大きさを超えた時(大きく出すのはここ 1 か所)
const SHAKE_MS := 220
const FLASH_MS := 90  # 弾いた物を白く光らせる長さ
const SIZE_BUMP_MS := 200  # 大きさの数字が跳ねる長さ(FR-6)
const SIZE_BUMP_SCALE := 0.35
const MILESTONE_MS := 1600  # 区切りの大きな表示
const SHAKE_BREAK := 10.0  # 建物が割れた時の揺れ(px)
const SHAKE_HIT := 5.0  # 吐いた物が当たった時

# 飲める・飲めない・弾いたの見分け(ui/stage_view.gd、Phase 5。仕様書に無い値。判定は gobble.gd の can_absorb だけ)
const BIG_BAR_PX := 5.0  # 飲めない物の足元の帯の太さ(画面の px。帯の幅は当たりの幅)
const BIG_BAR_BUILDING_PX := 10.0  # 飲めない建物の帯の太さ(引いた時、暗くした建物が背景の街に紛れるので太く。0.5.1)
const BIG_BAR_BUMP := 2.2  # 弾いた直後は帯をこの倍に太くする
const BUMP_MARK_MS := 400  # 弾いた直後とみなす長さ
const SUCK_RING_PX := 3.0  # 強く吸う間に地面に出す、吸う範囲の輪の線の太さ(画面の px)
const BG_PARALLAX := 0.25  # 奥の背景が、地面の画面での動きに付いていく割合(区域ごとの背景、FR-21)
const BG_ZOOM_EXP := 0.5  # 背景の縮み = カメラの寄り ^ これ(遠くの物は地面ほど縮まない)

# 効果音(audio/sfx.gd)
const SFX_VOLUME_DB := -6.0
const SFX_VOICES := 8
const BGM_VOLUME_DB := -8.0  # 曲(audio/bgm.gd)。設定の音量を掛ける前の大きさ(Phase 4 で足した。目安)
const GOBBLE_PITCH := [0.15, 1.6, 7, -5]  # 物の大きさ(m)[小, 大] → 半音 [小, 大]。小さい物ほど高い
const SFX_JITTER := [0.0, 0.7, -0.5, 1.2, -1.0, 0.3, -0.8]  # よく続けて鳴る音を鳴らすたびに足す半音(順に回す。Phase 5、目安)

# --smoke(ui/main.gd)
const SMOKE_TIMEOUT_SECONDS := 280.0  # tools/gd.py の smoke の待ち(300 秒)より短く。Phase 4 で 12 面を通すので伸ばした
const REPLAY_STEPS_PER_FRAME := 32  # 記録を流す時(--smoke だけ)の 1 フレームの step の数
const SMOKE_MENU_FRAMES := 3  # --smoke で画面が出てから押すまでのフレーム
